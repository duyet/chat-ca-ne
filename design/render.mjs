// Renders the art to App/Assets.xcassets with a headless Chrome.
//
//   CHROME=/path/to/chrome node design/render.mjs [name filter]
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { KINDS, body, defs, eye, head, rump, slice, tail } from "./fish.mjs";
import { map } from "./map.mjs";
import { PARTS, icon, knife } from "./parts.mjs";
import { SCENES, oil } from "./scenes.mjs";
import { EXTRAS, TOPPINGS, topping } from "./toppings.mjs";

const chrome = process.env.CHROME;
if (!chrome) throw new Error("Set CHROME to a Chrome or Chromium binary");
const filter = process.argv[2] ?? "";
const assets = new URL("../App/Assets.xcassets/", import.meta.url).pathname;
const temp = mkdtempSync(join(tmpdir(), "art-"));
const info = { info: { author: "xcode", version: 1 } };

function shoot(svg, view, width, height, file) {
  const page = join(temp, "page.html");
  writeFileSync(page, `<!doctype html><style>body{margin:0}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" viewBox="${view}" width="${width}" height="${height}">${svg}</svg>`);
  execFileSync(chrome, ["--headless", "--no-sandbox", "--allow-file-access-from-files", "--hide-scrollbars", "--force-device-scale-factor=1", "--default-background-color=00000000", `--window-size=${width},${height}`, `--screenshot=${file}`, `file://${page}`], { stdio: "ignore", timeout: 60000 });
}

/** `atlas` groups small pictures into one texture. */
function save(name, atlas, svg, view, width, height) {
  if (!name.toLowerCase().includes(filter.toLowerCase())) return;
  const folder = join(assets, atlas ? `${atlas}.spriteatlas` : "", `${name}.imageset`);
  mkdirSync(folder, { recursive: true });
  if (atlas) writeFileSync(join(assets, `${atlas}.spriteatlas`, "Contents.json"), JSON.stringify(info));
  shoot(svg, view, Math.round(width), Math.round(height), join(folder, `${name}.png`));
  writeFileSync(join(folder, "Contents.json"), JSON.stringify({ images: [{ filename: `${name}.png`, idiom: "universal" }], ...info }));
  console.log(name);
}
const centred = (w, h) => `${-w / 2} ${-h / 2} ${w} ${h}`;

for (const k of Object.keys(KINDS)) {
  // FishNode.swift uses the same canvas: 2.7 L wide and 3.6 H high.
  const { L, H } = KINDS[k];
  const [w, h] = [2.7 * L, 3.6 * H];
  const px = k === "ho" ? 2 : 2.4;
  for (const [part, draw] of Object.entries({ body, tail, head, rump, slice })) save(`${k}-${part}`, "Fish", defs(k) + draw(k), centred(w, h), w * px, h * px);
}
/** The whole fish in one picture, for menus. */
const whole = (k) => {
  const e = eye(k);
  return `${defs(k)}<g transform="translate(${-0.62 * KINDS[k].L} 0)">${tail(k)}</g>${body(k)}<g transform="translate(${e.x + e.r * 0.25} ${e.y}) scale(${e.r / 50})">${PARTS.pupil[2]}</g>`;
};
for (const [k, { L, H }] of Object.entries(KINDS)) save(`${k}-whole`, null, whole(k), centred(2.5 * L, 3.5 * H), (2.5 * L * 480) / (2.5 * L), (3.5 * H * 480) / (2.5 * L));
for (const kind of Object.keys(TOPPINGS)) {
  // ToppingNode in GameScene.swift uses the same margin of 12.
  const { width, height, svg } = topping(kind);
  save(`top-${kind}`, "Toppings", svg, centred(width, height), width * 2.5, height * 2.5);
}
for (const [name, [w, h, svg]] of Object.entries({ ...PARTS, ...EXTRAS })) save(name, "Effects", svg, centred(w, h), w * 2, h * 2);
for (const style of ["thep", "tre", "vang"]) save(`knife-${style}`, "Effects", knife(style), "0 0 132 350", 264, 700);
for (const [name, scene] of Object.entries(SCENES)) {
  save(`${name}-back`, null, scene.backdrop(), "0 0 1600 738", 1920, 886);
  save(`${name}-board`, null, scene.board(), "-80 0 1440 600", 2592, 1080);
}
save("map", null, map(assets), "0 0 1600 738", 1920, 886);
save("oil", null, oil(), "0 0 1000 460", 1500, 690);

const loc = KINDS.loc, e = eye("loc");
const hero = `${defs("loc")}<g transform="translate(${-0.62 * loc.L} 0) rotate(10)">${tail("loc")}</g>${body("loc")}<g transform="translate(${e.x + 5} ${e.y - 4}) scale(${e.r / 50})">${PARTS.pupil[2]}</g><path d="M${e.x - 18} ${e.y - 22}L${e.x + 14} ${e.y - 17}" stroke="#3B2116" stroke-width="7" stroke-linecap="round"/>`;
if ("icon".includes(filter)) shoot(icon(hero), "0 0 1024 1024", 1024, 1024, join(assets, "AppIcon.appiconset/icon.png"));
// The launch screen: the hero on its own, 260 by 160 points.
save("launch-fish", null, `<g transform="rotate(-10)">${hero}</g>`, centred(325, 200), 780, 480);
rmSync(temp, { recursive: true });
