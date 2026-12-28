// Renders the art to App/Assets.xcassets with a headless Chrome.
//
//   CHROME=/path/to/chrome node design/render.mjs [name filter]
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { KINDS, body, defs, eye, tail } from "./fish.mjs";
import { TALL, map } from "./map.mjs";
import { STAIN_KINDS, WOODS, crumb, cut, fray, graze, stain, wound } from "./cuts.mjs";
import { PARTS, icon, knife } from "./parts.mjs";
import { PROPS } from "./props.mjs";
import { FINDS, GUISES, guiseBody, guiseTail, guiseWhole } from "./secrets.mjs";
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
  for (const [part, draw] of Object.entries({ body, tail })) save(`${k}-${part}`, "Fish", defs(k) + draw(k), centred(w, h), w * px, h * px);
}
/** The whole fish in one picture, for menus. */
const whole = (k) => {
  const e = eye(k);
  return `${defs(k)}<g transform="translate(${-0.62 * KINDS[k].L} 0)">${tail(k)}</g>${body(k)}<g transform="translate(${e.x + e.r * 0.25} ${e.y}) scale(${e.r / 50})">${PARTS.pupil[2]}</g>`;
};
for (const [k, { L, H }] of Object.entries(KINDS)) save(`${k}-whole`, null, whole(k), centred(2.5 * L, 3.5 * H), (2.5 * L * 480) / (2.5 * L), (3.5 * H * 480) / (2.5 * L));
for (const [name, [k]] of Object.entries(GUISES)) {
  const { L, H } = KINDS[k];
  save(`${k}-${name}-body`, "Fish", guiseBody(name), centred(2.7 * L, 3.6 * H), 2.7 * L * 2.4, 3.6 * H * 2.4);
  save(`${k}-${name}-tail`, "Fish", guiseTail(name), centred(2.7 * L, 3.6 * H), 2.7 * L * 2.4, 3.6 * H * 2.4);
  save(`${k}-${name}-whole`, null, guiseWhole(name), centred(2.5 * L, 3.5 * H), 480, (3.5 * H * 480) / (2.5 * L));
}
for (const kind of Object.keys(TOPPINGS)) {
  // ToppingNode in GameScene.swift uses the same margin of 12.
  const { width, height, svg } = topping(kind);
  save(`top-${kind}`, "Toppings", svg, centred(width, height), width * 2.5, height * 2.5);
}
for (const [name, [w, h, svg]] of Object.entries({ ...PARTS, ...EXTRAS, ...FINDS, ...PROPS })) save(name, "Effects", svg, centred(w, h), w * 2, h * 2);
for (const style of ["thep", "tre", "vang", "kho"]) {
  // Three upgrades change the look, and five change it again.
  ["", "-3", "-5"].forEach((grade, i) => save(`knife-${style}${grade}`, "Effects", knife(style, i), "0 0 132 350", 264, 700));
}
// CutMarks.swift uses the same canvas: 40 by 130, and 40 by 440 for a slice.
for (const wood of Object.keys(WOODS)) {
  for (const style of ["thep", "tre", "vang"]) for (const n of [0, 1, 2]) save(`cut-${wood}-${style}-${n}`, "Cuts", cut(wood, style, n), centred(40, 130), 100, 325);
  for (const style of ["thep", "tre", "vang"]) save(`cut-${wood}-${style}-long`, "Cuts", cut(wood, style, 0, true), centred(40, 440), 80, 880);
  for (const n of [0, 1, 2]) save(`fray-${wood}-${n}`, "Cuts", fray(wood, n), centred(64, 44), 160, 110);
}
save("wound", "Cuts", wound, centred(32, 130), 96, 390);
save("graze", "Cuts", graze, centred(32, 70), 96, 210);
save("crumb", "Cuts", crumb, centred(24, 16), 48, 32);
for (const kind of STAIN_KINDS) save(`stain-${kind}`, "Cuts", stain(kind), centred(140, 100), 280, 200);
for (const [name, scene] of Object.entries(SCENES)) {
  save(`${name}-back`, null, scene.backdrop(), "0 -431 1600 1600", 1920, 1920);
  save(`${name}-board`, null, scene.board(), "-80 0 1440 600", 2592, 1080);
}
save("map", null, map(assets), "0 0 1600 738", 1920, 886);
save("map-tall", null, map(assets, TALL, 900, 1300), "0 0 900 1300", 1260, 1820);
save("oil", null, oil(), "0 0 1000 460", 1500, 690);

const loc = KINDS.loc, e = eye("loc");
const hero = `${defs("loc")}<g transform="translate(${-0.62 * loc.L} 0) rotate(10)">${tail("loc")}</g>${body("loc")}<g transform="translate(${e.x + 5} ${e.y - 4}) scale(${e.r / 50})">${PARTS.pupil[2]}</g><path d="M${e.x - 18} ${e.y - 22}L${e.x + 14} ${e.y - 17}" stroke="#3B2116" stroke-width="7" stroke-linecap="round"/>`;
if ("icon".includes(filter)) shoot(icon(hero), "0 0 1024 1024", 1024, 1024, join(assets, "AppIcon.appiconset/icon.png"));
// The launch screen: the hero on its own, 260 by 160 points.
save("launch-fish", null, `<g transform="rotate(-10)">${hero}</g>`, centred(325, 200), 780, 480);
rmSync(temp, { recursive: true });
