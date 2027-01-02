// Compares the texts in docs/store with App Store Connect, or writes them.
//   node docs/store/push.mjs            check: GET only, prints differing field names
//   node docs/store/push.mjs apply      PATCH only changed fields on editable records
// Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (the text of the .p8 key).
import crypto from "node:crypto";
import { pathToFileURL } from "node:url";
import { parseStoreFile } from "./check.mjs";

const ASC = "https://api.appstoreconnect.apple.com";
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

/**
 * Pure comparison. `local` and `remote` map locale -> field -> text.
 * `diffs` holds every differing field name; `patches` holds only what apply may
 * write: an editable iOS version is required for any write, and an editable app
 * info is required for name and subtitle.
 */
export function compare({ local, remote, appInfoState, versionState }) {
  const versionEditable = EDITABLE.has(versionState);
  const appInfoEditable = EDITABLE.has(appInfoState);
  const diffs = [];
  const patches = [];
  for (const [locale, fields] of Object.entries(local)) {
    for (const [field, value] of Object.entries(fields)) {
      if ((remote[locale]?.[field] ?? "") === value) continue;
      diffs.push({ locale, field });
      if (!versionEditable) continue;
      if (INFO_FIELDS.has(field) && !appInfoEditable) continue;
      patches.push({ locale, field, value });
    }
  }
  return { versionEditable, appInfoEditable, diffs, patches };
}

function jwt() {
  const now = Math.floor(Date.now() / 1000);
  const header = Buffer.from(
    JSON.stringify({ alg: "ES256", kid: process.env.ASC_KEY_ID, typ: "JWT" }),
  ).toString("base64url");
  const payload = Buffer.from(
    JSON.stringify({
      iss: process.env.ASC_ISSUER_ID,
      iat: now,
      exp: now + 19 * 60,
      aud: "appstoreconnect-v1",
    }),
  ).toString("base64url");
  const data = `${header}.${payload}`;
  const sig = crypto.sign("sha256", Buffer.from(data), {
    key: crypto.createPrivateKey(process.env.ASC_KEY_P8),
    dsaEncoding: "ieee-p1363",
  });
  return `${data}.${sig.toString("base64url")}`;
}

// Error messages carry only the method and path: never the key, token or texts.
async function api(method, path, body) {
  const response = await fetch(ASC + path, {
    method,
    headers: {
      Authorization: `Bearer ${jwt()}`,
      Accept: "application/json",
      ...(body ? { "Content-Type": "application/json" } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
    signal: AbortSignal.timeout(30_000),
  });
  if (!response.ok) throw new Error(`${method} ${path} -> ${response.status}`);
  const text = await response.text();
  return text ? JSON.parse(text) : null;
}

async function main(mode) {
  for (const name of ["ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8"]) {
    if (!process.env[name]) throw new Error(`Missing ${name}`);
  }
  const local = localTexts();

  const apps = await api("GET", `/v1/apps?filter[bundleId]=${encodeURIComponent(BUNDLE_ID)}&limit=20`);
  const app = apps.data.find((a) => a.attributes?.bundleId === BUNDLE_ID);
  if (!app) throw new Error(`No app with bundle id ${BUNDLE_ID} in App Store Connect.`);

  const [infos, versions] = await Promise.all([
    api("GET", `/v1/apps/${app.id}/appInfos?limit=200`),
    api("GET", `/v1/apps/${app.id}/appStoreVersions?filter[platform]=IOS&limit=200`),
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
      ? api("GET", `/v1/appInfoLocalizations?filter[appInfo]=${info.id}&limit=200`)
      : Promise.resolve({ data: [] }),
    version
      ? api("GET", `/v1/appStoreVersions/${version.id}/appStoreVersionLocalizations?limit=200`)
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
  });

  if (mode === "check") {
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
  for (const patch of result.patches) {
    const isInfo = INFO_FIELDS.has(patch.field);
    const loc = (isInfo ? infoById : versionById).get(patch.locale);
    if (!loc) {
      console.error(`No ${patch.locale} localization to update; not creating one.`);
      continue;
    }
    const type = isInfo ? "appInfoLocalizations" : "appStoreVersionLocalizations";
    const key = `${type}:${loc.id}`;
    const body = bodies.get(key) ?? { type, id: loc.id, attributes: {} };
    body.attributes[patch.field] = patch.value;
    bodies.set(key, body);
  }
  for (const { type, id, attributes } of bodies.values()) {
    await api("PATCH", `/v1/${type}/${id}`, { data: { type, id, attributes } });
    console.log(`Updated ${type} ${id}: ${Object.keys(attributes).join(", ")}`);
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const mode = process.argv[2] ?? "check";
  if (mode !== "check" && mode !== "apply") {
    console.error("usage: push.mjs [check|apply]");
    process.exit(2);
  }
  main(mode).catch((error) => {
    console.error(error.message);
    process.exitCode = 1;
  });
}
