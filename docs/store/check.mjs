// Checks the App Store texts against Apple's limits.
//   node docs/store/check.mjs
import { readFileSync } from "node:fs";

let bad = 0;
for (const language of ["vi", "en"]) {
  const parts = readFileSync(new URL(`${language}.md`, import.meta.url), "utf8").split(/^## /m).slice(1);
  const limits = [30, 30, 170, 100, 4000];
  parts.forEach((part, i) => {
    const [title, ...rest] = part.split("\n");
    const size = [...rest.join("\n").trim()].length;
    if (size > limits[i]) bad++;
    console.log(`${language} ${title}: ${size}${size > limits[i] ? " TOO LONG" : ""}`);
  });
}
process.exit(bad ? 1 : 0);
