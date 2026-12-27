// After an upload, asks App Store Connect whether that build number exists.
// "Upload succeeded" is not proof: Apple can still reject the build.
//
//   node scripts/testflight-confirm.mjs exists    exit 0 when the build is there
//   node scripts/testflight-confirm.mjs confirm   wait for it, up to 45 minutes
//
// Env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, BUILD_NUMBER.
import { readFileSync } from "node:fs";
import { appConfig } from "./app-config.mjs";
import { ascClient, signAppStoreJwt } from "./asc-client.mjs";

const BAD = new Set(["FAILED", "INVALID"]);
// Apple once took 24 minutes to show an aidr build.
const POLLS = 90;
const POLL_SECONDS = 30;

const asc = ascClient(() =>
  signAppStoreJwt(readFileSync(process.env.ASC_KEY_PATH, "utf8"), {
    keyId: process.env.ASC_KEY_ID,
    issuer: process.env.ASC_ISSUER_ID,
  }),
);

/** The processing state of the build, or null when it is not there. */
async function lookup(build) {
  const { bundleId } = appConfig();
  const apps = await asc("GET", `/v1/apps?filter[bundleId]=${encodeURIComponent(bundleId)}&fields[apps]=bundleId`);
  const app = apps.data.find((a) => a.attributes.bundleId === bundleId);
  if (!app) throw new Error(`App Store Connect has no app with the bundle id ${bundleId}.`);
  const builds = await asc(
    "GET",
    `/v1/builds?filter[app]=${app.id}&filter[version]=${build}&limit=5&fields[builds]=version,processingState`,
  );
  return builds.data.find((b) => b.attributes.version === build)?.attributes.processingState ?? null;
}

async function confirm(build) {
  for (let poll = 1; poll <= POLLS; poll++) {
    // A dropped connection is not an answer. Ask again.
    const state = await lookup(build).catch((error) => {
      console.log(`lookup failed: ${error.message}`);
      return null;
    });
    console.log(`[${poll}/${POLLS}] build ${build}: ${state ?? "not there yet"}`);
    if (BAD.has(state)) throw new Error(`Apple marked build ${build} ${state}.`);
    if (state) return;
    await new Promise((resolve) => setTimeout(resolve, POLL_SECONDS * 1000));
  }
  throw new Error(`App Store Connect still has no build ${build}.`);
}

const build = process.env.BUILD_NUMBER ?? "";
if (!/^\d+$/.test(build)) throw new Error("BUILD_NUMBER must be digits");
if (process.argv[2] === "exists") {
  const state = await lookup(build);
  process.exitCode = state && !BAD.has(state) ? 0 : 1;
} else if (process.argv[2] === "confirm") {
  await confirm(build);
} else {
  console.error("usage: testflight-confirm.mjs exists|confirm");
  process.exit(2);
}
