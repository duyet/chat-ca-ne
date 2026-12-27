// The app name and bundle id, from the one place that sets them.
import { readFileSync } from "node:fs";

export function parseConfig(text) {
  const read = (key) => {
    const value = text.match(new RegExp(`^${key}\\s*=\\s*(.+?)\\s*$`, "m"))?.[1];
    if (!value) throw new Error(`Config/App.xcconfig has no ${key}`);
    return value;
  };
  return { name: read("APP_DISPLAY_NAME"), bundleId: read("APP_BUNDLE_ID") };
}

export const appConfig = () =>
  parseConfig(readFileSync(new URL("../Config/App.xcconfig", import.meta.url), "utf8"));
