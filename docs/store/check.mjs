// Checks the App Store texts against Apple's limits.
//   node docs/store/check.mjs
import { readFileSync } from "node:fs";
import { pathToFileURL } from "node:url";

// Section order in both en.md and vi.md.
export const FIELDS = ["name", "subtitle", "promotionalText", "keywords", "description", "whatsNew"];

export function parseStoreFile(language) {
  const parts = readFileSync(new URL(`${language}.md`, import.meta.url), "utf8").split(/^## /m).slice(1);
  return parts.map((part, i) => {
    const [title, ...rest] = part.split("\n");
    return { field: FIELDS[i], title, text: rest.join("\n").trim() };
  });
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let bad = 0;
  for (const language of ["vi", "en"]) {
    const limits = [30, 30, 170, 100, 4000];
    parseStoreFile(language).forEach(({ title, text }, i) => {
      const size = [...text].length;
      if (size > limits[i]) bad++;
      console.log(`${language} ${title}: ${size}${size > limits[i] ? " TOO LONG" : ""}`);
    });
  }
  process.exit(bad ? 1 : 0);
}
