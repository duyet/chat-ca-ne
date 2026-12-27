// TestFlight signing with the team's one Apple Distribution certificate, kept
// as the IOS_DIST_P12 and IOS_DIST_P12_PASSWORD secrets. Adapted from duyet/aidr.
//
// `setup` imports the certificate into a temporary keychain, finds this app's
// App Store profile by name (or makes it once), installs it and writes the
// export options. `cleanup` removes the keychain. It never makes or revokes a
// certificate and never registers a bundle id: a person does that once.
//
//   node scripts/ci-signing.mjs setup     (sets the "profile" step output)
//   node scripts/ci-signing.mjs cleanup
//
// Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8 (the text of the .p8 file),
// APPLE_TEAM_ID, IOS_DIST_P12 (base64), IOS_DIST_P12_PASSWORD. `setup` leaves
// the key in a file and gives its path to the later steps as ASC_KEY_PATH.
import { execFileSync } from "node:child_process";
import { randomBytes } from "node:crypto";
import { appendFileSync, existsSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { appConfig } from "./app-config.mjs";
import { ascClient, signAppStoreJwt } from "./asc-client.mjs";

const PROFILE = "Ca Loc Li Don App Store CI";
const WWDR = "https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer";
const TEMP = process.env.RUNNER_TEMP || "build";
const KEYCHAIN = join(TEMP, "ci-sign.keychain-db");
const API_KEY = join(TEMP, "asc.p8");
const SECRETS = [
  "ASC_KEY_ID",
  "ASC_ISSUER_ID",
  "ASC_KEY_P8",
  "APPLE_TEAM_ID",
  "IOS_DIST_P12",
  "IOS_DIST_P12_PASSWORD",
];

const asc = ascClient(() =>
  signAppStoreJwt(process.env.ASC_KEY_P8, {
    keyId: process.env.ASC_KEY_ID,
    issuer: process.env.ASC_ISSUER_ID,
  }),
);

const sh = (cmd, args, env) =>
  execFileSync(cmd, args, { stdio: ["ignore", "pipe", "pipe"], env: { ...process.env, ...env } });

/** The Apple certificate record whose content matches the one in the .p12. */
async function certificateId(p12, password) {
  // macOS ships LibreSSL; OpenSSL 3 reads the same file only with -legacy.
  const read = (extra) =>
    sh(
      "/usr/bin/openssl",
      ["pkcs12", ...extra, "-in", p12, "-clcerts", "-nokeys", "-passin", "env:P12_PASS"],
      { P12_PASS: password },
    );
  let pem;
  try {
    pem = read([]);
  } catch {
    pem = read(["-legacy"]);
  }
  const pemFile = join(TEMP, "ci-sign.pem");
  writeFileSync(pemFile, pem);
  const der = sh("/usr/bin/openssl", ["x509", "-in", pemFile, "-outform", "DER"]).toString("base64");
  const { data } = await asc("GET", "/v1/certificates?filter[certificateType]=DISTRIBUTION&limit=200");
  const match = data.find((cert) => cert.attributes.certificateContent === der);
  if (!match)
    throw new Error("IOS_DIST_P12 holds no Apple Distribution certificate this team still has.");
  return match.id;
}

async function bundleRecord(identifier) {
  const { data } = await asc(
    "GET",
    `/v1/bundleIds?filter[identifier]=${encodeURIComponent(identifier)}&limit=20`,
  );
  const bundle = data.find((b) => b.attributes.identifier === identifier);
  if (!bundle)
    throw new Error(`${identifier} is not registered with Apple. Register it once, then run this again.`);
  return bundle;
}

/** The App Store profile for that bundle and certificate, made once and reused. */
async function ensureProfile(certId, bundle) {
  const found = await asc(
    "GET",
    `/v1/profiles?filter[name]=${encodeURIComponent(PROFILE)}&include=certificates,bundleId&limit=20`,
  );
  for (const p of found.data.filter((p) => p.attributes.name === PROFILE)) {
    const certs = p.relationships?.certificates?.data?.map((c) => c.id) ?? [];
    const sameBundle = p.relationships?.bundleId?.data?.id === bundle.id;
    if (p.attributes.profileState === "ACTIVE" && certs.includes(certId) && sameBundle) return p;
    // Expired, or made for another certificate or bundle id: replace it.
    await asc("DELETE", `/v1/profiles/${p.id}`);
  }
  const made = await asc("POST", "/v1/profiles", {
    data: {
      type: "profiles",
      attributes: { name: PROFILE, profileType: "IOS_APP_STORE" },
      relationships: {
        bundleId: { data: { type: "bundleIds", id: bundle.id } },
        certificates: { data: [{ type: "certificates", id: certId }] },
      },
    },
  });
  return made.data;
}

const exportOptions = (teamId, bundleId) => `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>manual</string>
  <key>signingCertificate</key><string>Apple Distribution</string>
  <key>provisioningProfiles</key>
  <dict>
    <key>${bundleId}</key><string>${PROFILE}</string>
  </dict>
  <key>teamID</key><string>${teamId}</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
`;

async function setup() {
  const missing = SECRETS.filter((name) => !process.env[name]);
  if (missing.length) throw new Error(`Missing secrets: ${missing.join(", ")}. Nothing was sent to Apple.`);
  mkdirSync("build", { recursive: true });
  const { bundleId } = appConfig();
  const password = process.env.IOS_DIST_P12_PASSWORD;
  const p12 = join(TEMP, "ci-sign.p12");
  writeFileSync(p12, Buffer.from(process.env.IOS_DIST_P12, "base64"));
  const bundle = await bundleRecord(bundleId);
  const profile = await ensureProfile(await certificateId(p12, password), bundle);
  for (const folder of [
    "Library/MobileDevice/Provisioning Profiles",
    "Library/Developer/Xcode/UserData/Provisioning Profiles",
  ]) {
    mkdirSync(join(homedir(), folder), { recursive: true });
    writeFileSync(
      join(homedir(), folder, `${profile.attributes.uuid}.mobileprovision`),
      Buffer.from(profile.attributes.profileContent, "base64"),
    );
  }

  const keychainPassword = randomBytes(18).toString("base64url");
  console.log(`::add-mask::${keychainPassword}`);
  sh("security", ["create-keychain", "-p", keychainPassword, KEYCHAIN]);
  sh("security", ["set-keychain-settings", "-lut", "21600", KEYCHAIN]);
  sh("security", ["unlock-keychain", "-p", keychainPassword, KEYCHAIN]);
  const wwdr = join(TEMP, "AppleWWDRCAG3.cer");
  sh("curl", ["-fsSL", "-o", wwdr, WWDR]);
  sh("security", ["import", wwdr, "-k", KEYCHAIN, "-T", "/usr/bin/codesign"]);
  sh("security", [
    "import", p12, "-k", KEYCHAIN, "-P", password, "-T", "/usr/bin/codesign", "-T", "/usr/bin/security",
  ]);
  sh("security", [
    "set-key-partition-list", "-S", "apple-tool:,apple:,codesign:", "-s", "-k", keychainPassword, KEYCHAIN,
  ]);
  const existing = sh("security", ["list-keychains", "-d", "user"])
    .toString()
    .split("\n")
    .map((line) => line.trim().replace(/^"|"$/g, ""))
    .filter(Boolean);
  sh("security", ["list-keychains", "-d", "user", "-s", KEYCHAIN, ...existing]);
  rmSync(p12);

  writeFileSync("build/ExportOptions.plist", exportOptions(process.env.APPLE_TEAM_ID, bundleId));
  if (process.env.GITHUB_OUTPUT) appendFileSync(process.env.GITHUB_OUTPUT, `profile=${PROFILE}\n`);
  writeFileSync(API_KEY, process.env.ASC_KEY_P8, { mode: 0o600 });
  if (process.env.GITHUB_ENV) appendFileSync(process.env.GITHUB_ENV, `ASC_KEY_PATH=${API_KEY}\n`);
  console.log(`Signing ${bundleId} with the profile "${PROFILE}".`);
}

function cleanup() {
  rmSync(API_KEY, { force: true });
  rmSync(join(TEMP, "ci-sign.p12"), { force: true });
  if (existsSync(KEYCHAIN)) sh("security", ["delete-keychain", KEYCHAIN]);
}

const commands = { setup, cleanup };
const run = commands[process.argv[2]];
if (!run) {
  console.error("usage: ci-signing.mjs setup|cleanup");
  process.exit(2);
}
await run();
