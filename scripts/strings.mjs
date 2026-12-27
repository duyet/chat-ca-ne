// Makes App/Localizable.xcstrings from Strings/<language>.json.
//
// Each file holds "text" (key: words, or {one, other} for a number that changes
// the words) and "taunts" (voice.cause: lines). GameCore's StringsTests checks
// the files. With --check, this only says whether the catalog is up to date.
import { readFileSync, readdirSync, writeFileSync } from "node:fs";

const root = new URL("..", import.meta.url).pathname;
const target = `${root}App/Localizable.xcstrings`;
const strings = {};

for (const file of readdirSync(`${root}Strings`).filter((name) => name.endsWith(".json")).sort()) {
  const language = file.replace(".json", "");
  const { text, taunts } = JSON.parse(readFileSync(`${root}Strings/${file}`, "utf8"));
  const unit = (value) => ({ stringUnit: { state: "translated", value } });
  const add = (key, entry) => {
    strings[key] ??= { extractionState: "manual", localizations: {} };
    strings[key].localizations[language] = entry;
  };
  for (const [key, words] of Object.entries(text)) {
    if (typeof words === "string") add(key, unit(words));
    else add(key, { variations: { plural: Object.fromEntries(Object.entries(words).map(([n, w]) => [n, unit(w)])) } });
  }
  for (const [pool, lines] of Object.entries(taunts)) lines.forEach((line, i) => add(`taunt.${pool}.${i}`, unit(line)));
}

const sorted = Object.fromEntries(Object.entries(strings).sort(([a], [b]) => (a < b ? -1 : 1)));
const catalog = JSON.stringify({ sourceLanguage: "en", strings: sorted, version: "1.0" }, null, 1) + "\n";
if (process.argv.includes("--check")) {
  if (readFileSync(target, "utf8") !== catalog) {
    console.error("App/Localizable.xcstrings is old. Run: node scripts/strings.mjs");
    process.exit(1);
  }
} else {
  writeFileSync(target, catalog);
  console.log(`${Object.keys(sorted).length} keys`);
}
