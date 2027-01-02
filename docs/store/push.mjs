// Compares the texts in docs/store with App Store Connect, or writes them.
//   node docs/store/push.mjs            check: GET only, prints differing field names
//   node docs/store/push.mjs apply      PATCH only changed fields on editable records
// Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (the text of the .p8 key).
import { pathToFileURL } from "node:url";
import { ascClient, redact, signAppStoreJwt } from "../../scripts/asc-client.mjs";
import { parseStoreFile } from "./check.mjs";

const BUNDLE_ID = "oneni.chatcane.app";
const LOCALES = { en: "en-US", vi: "vi" };
const INFO_FIELDS = new Set(["name", "subtitle"]);

export const EDITABLE = new Set([
  "PREPARE_FOR_SUBMISSION",
  "DEVELOPER_REJECTED",
  "REJECTED",
  "METADATA_REJECTED",
  "INVALID_BINARY",
]);

/** The local texts, keyed by App Store Connect locale. */
export function localTexts() {
  return Object.fromEntries(
    Object.entries(LOCALES).map(([file, locale]) => [
      locale,
      Object.fromEntries(parseStoreFile(file).map(({ field, text }) => [field, text])),
    ]),
  );
}

/** Version in the What's New heading of en.md and vi.md, or null if they disagree. */
export function whatsNewVersion() {
  const versions = ["en", "vi"].map(
    (language) => parseStoreFile(language).at(-1).title.match(/\d+(?:\.\d+)+/)?.[0] ?? null,
  );
  return versions[0] && versions[0] === versions[1] ? versions[0] : null;
}

const asc = ascClient(() =>
  signAppStoreJwt(process.env.ASC_KEY_P8, {
    keyId: process.env.ASC_KEY_ID,
    issuer: process.env.ASC_ISSUER_ID,
  }),
);

/**
 * Pure comparison. `local` and `remote` map locale -> field -> text.
 * `diffs` holds every differing field name; `patches` holds only what apply may
 * write: an editable iOS version is required for any write, an editable app
 * info is required for name and subtitle, and What's New is written only when
 * the version in its heading matches the editable version.
 */
export function compare({
  local,
  remote,
  appInfoState,
  versionState,
  versionString,
  whatsNewVersion: docsVersion,
}) {
  const versionEditable = EDITABLE.has(versionState);
  const appInfoEditable = EDITABLE.has(appInfoState);
  const whatsNewMatches = docsVersion != null && docsVersion === versionString;
  const whatsNewReason = whatsNewMatches
    ? null
    : `What's New is for ${docsVersion ?? "an unknown version"}, but the editable iOS version is ${versionString ?? "missing"}`;
  const diffs = [];
  const patches = [];
  for (const [locale, fields] of Object.entries(local)) {
    for (const [field, value] of Object.entries(fields)) {
      if ((remote[locale]?.[field] ?? "") === value) continue;
      diffs.push({ locale, field });
      if (!versionEditable) continue;
      if (INFO_FIELDS.has(field) && !appInfoEditable) continue;
      if (field === "whatsNew" && !whatsNewMatches) continue;
      patches.push({ locale, field, value });
    }
  }
  return {
    versionEditable,
    appInfoEditable,
    whatsNewMatches,
    whatsNewReason,
    diffs,
    patches,
  };
}

async function main(mode) {
  for (const name of ["ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8"]) {
    if (!process.env[name]) throw new Error(`Missing ${name}`);
  }
  const local = localTexts();
  const docsVersion = whatsNewVersion();

  const apps = await asc("GET", `/v1/apps?filter[bundleId]=${encodeURIComponent(BUNDLE_ID)}&limit=20`);
  const app = apps.data.find((a) => a.attributes?.bundleId === BUNDLE_ID);
  if (!app) throw new Error(`No app with bundle id ${BUNDLE_ID} in App Store Connect.`);

  const [infos, versions] = await Promise.all([
    asc("GET", `/v1/apps/${app.id}/appInfos?limit=200`),
    asc("GET", `/v1/apps/${app.id}/appStoreVersions?filter[platform]=IOS&limit=200`),
  ]);
  const newest = (a, b) =>
    String(b.attributes.versionString).localeCompare(String(a.attributes.versionString), undefined, {
      numeric: true,
    });
  const iosVersions = versions.data.filter((v) => v.attributes?.platform === "IOS").sort(newest);
  const info = infos.data.find((i) => EDITABLE.has(i.attributes?.appStoreState)) ?? infos.data[0];
  const version = iosVersions.find((v) => EDITABLE.has(v.attributes?.appStoreState)) ?? iosVersions[0];

  const [infoLocs, versionLocs] = await Promise.all([
    info
      ? asc("GET", `/v1/appInfos/${info.id}/appInfoLocalizations?limit=200`)
      : Promise.resolve({ data: [] }),
    version
      ? asc("GET", `/v1/appStoreVersions/${version.id}/appStoreVersionLocalizations?limit=200`)
      : Promise.resolve({ data: [] }),
  ]);

  const remote = {};
  for (const loc of infoLocs.data) {
    const locale = loc.attributes?.locale;
    if (!locale) continue;
    remote[locale] = {
      ...remote[locale],
      name: loc.attributes.name ?? "",
      subtitle: loc.attributes.subtitle ?? "",
    };
  }
  for (const loc of versionLocs.data) {
    const locale = loc.attributes?.locale;
    if (!locale) continue;
    remote[locale] = {
      ...remote[locale],
      keywords: loc.attributes.keywords ?? "",
      promotionalText: loc.attributes.promotionalText ?? "",
      description: loc.attributes.description ?? "",
      whatsNew: loc.attributes.whatsNew ?? "",
    };
  }

  const result = compare({
    local,
    remote,
    appInfoState: info?.attributes?.appStoreState,
    versionState: version?.attributes?.appStoreState,
    versionString: version?.attributes?.versionString,
    whatsNewVersion: docsVersion,
  });
  const whatsNewNote = result.whatsNewMatches
    ? null
    : `What's New was left alone: ${result.whatsNewReason}.`;

  if (mode === "check") {
    if (whatsNewNote) console.log(whatsNewNote);
    for (const locale of Object.keys(local)) {
      const fields = result.diffs.filter((d) => d.locale === locale).map((d) => d.field);
      console.log(`${locale}: ${fields.length ? fields.join(", ") : "no differences"}`);
    }
    return;
  }

  if (!result.versionEditable || !version) {
    console.error("No editable iOS version in App Store Connect; nothing was written.");
    process.exitCode = 1;
    return;
  }

  const byLocale = (list) => new Map(list.map((l) => [l.attributes.locale, l]));
  const infoById = byLocale(infoLocs.data);
  const versionById = byLocale(versionLocs.data);
  const bodies = new Map();
  const missing = new Set();
  for (const patch of result.patches) {
    const isInfo = INFO_FIELDS.has(patch.field);
    const loc = (isInfo ? infoById : versionById).get(patch.locale);
    if (!loc) {
      missing.add(patch.locale);
      continue;
    }
    const type = isInfo ? "appInfoLocalizations" : "appStoreVersionLocalizations";
    const key = `${type}:${loc.id}`;
    const body = bodies.get(key) ?? { type, id: loc.id, attributes: {} };
    body.attributes[patch.field] = patch.value;
    bodies.set(key, body);
  }
  for (const { type, id, attributes } of bodies.values()) {
    await asc("PATCH", `/v1/${type}/${id}`, { data: { type, id, attributes } });
    console.log(`Updated ${type} ${id}: ${Object.keys(attributes).join(", ")}`);
  }
  if (whatsNewNote) console.log(whatsNewNote);
  for (const locale of missing) {
    console.error(`No ${locale} localization in App Store Connect; not creating one.`);
  }
  if (!result.whatsNewMatches || missing.size) process.exitCode = 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const mode = process.argv[2] ?? "check";
  if (mode !== "check" && mode !== "apply") {
    console.error("usage: push.mjs [check|apply]");
    process.exit(2);
  }
  main(mode).catch((error) => {
    console.error(redact(error.message));
    process.exitCode = 1;
  });
}
