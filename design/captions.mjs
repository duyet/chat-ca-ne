// Puts a caption over the raw App Store screenshots. Run:
//   CHROME=… FONT=<fontsource bungee files> IN=raw OUT=docs/store/art/screenshots node design/captions.mjs [name filter]
// In:  <device>-<vi|en>-<nn>-<scene>.png   Out: <device>-<vi|en>-<nn>.png, the same size.
import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, openSync, readSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

const { CHROME = "google-chrome", FONT, IN = "raw", OUT = "docs/store/art/screenshots" } = process.env;
const only = process.argv[2] ?? "";
const INK = "#3B2118";

const scenes = {
  taunt: ["Chặt hụt là nó cười liền", "Miss, and it laughs at you", "#2FA7A0"],
  slices: ["Dính đòn rồi, cắt tiếp!", "Got it? Keep slicing!", "#D8402F"],
  parry: ["Cá mà cũng rút dao?!", "The fish has a knife?!", "#F08A24"],
  foods: ["Thớt đầy món, khách khó chiều", "Full board, picky customers", "#4C8F3A"],
  market: ["Né ngang, né dọc, né hết", "It slides, hops and leaps", "#1F8296"],
  knives: ["Rèn dao cho bén", "Forge better knives", "#6A4C93"],
  skills: ["Luyện tay nghề", "Train your skills", "#3F6E9A"],
  map: ["20 màn, 5 căn bếp", "20 levels, 5 kitchens", "#E0702A"],
  hard: ["Trùm cuối lì hơn bạn", "Meet the stubborn boss", "#B8324A"],
};

const font = (set) => `url(data:font/woff2;base64,${readFileSync(join(FONT, `bungee-${set}-400-normal.woff2`)).toString("base64")})`;
const faces = `@font-face{font-family:B;src:${font("latin")};unicode-range:U+0-FF}@font-face{font-family:B;src:${font("vietnamese")};unicode-range:U+102-103,U+110-111,U+128-129,U+168-169,U+1A0-1A1,U+1AF-1B0,U+300-301,U+303-304,U+308-309,U+323,U+329,U+1EA0-1EF9,U+20AB}`;

/** Width and height from the PNG header. */
function size(path) {
  const head = Buffer.alloc(24);
  readSync(openSync(path, "r"), head, 0, 24, 0);
  return [head.readUInt32BE(16), head.readUInt32BE(20)];
}

mkdirSync(OUT, { recursive: true });
const work = mkdtempSync(join(tmpdir(), "captions-"));
for (const file of readdirSync(IN).sort()) {
  const [, name, language, scene] = file.match(/^(.+-(vi|en)-\d\d)-(\w+)\.png$/) ?? [];
  if (!scenes[scene] || !name.includes(only)) continue;
  const [w, h] = size(join(IN, file));
  const [vi, en, colour] = scenes[scene];
  const text = language === "vi" ? vi : en;
  const band = Math.round(h * 0.17), margin = Math.round(h * 0.04);
  const shotHeight = h - band - margin, shotWidth = Math.round((shotHeight * w) / h);
  // Bungee is about 0.72 em wide per letter.
  const letters = Math.min(band * 0.5, (w * 0.9) / (text.length * 0.72));
  const html = `<!doctype html><meta charset="utf-8"><style>${faces}
*{margin:0}body{width:${w}px;height:${h}px;overflow:hidden;background:repeating-conic-gradient(from 0deg at 50% 110%,#ffffff14 0 6deg,#0000 6deg 12deg),${colour}}
h1{height:${band}px;display:flex;align-items:center;justify-content:center;font:400 ${letters}px/1 B;color:#FFF6DC;white-space:nowrap;-webkit-text-stroke:${letters * 0.2}px ${INK};paint-order:stroke fill;padding-top:${letters * 0.12}px;box-sizing:border-box}
img{display:block;margin:0 auto;width:${shotWidth}px;height:${shotHeight}px;box-sizing:border-box;border:${Math.round(h * 0.006)}px solid ${INK};border-radius:${Math.round(h * 0.035)}px}</style>
<h1>${text}</h1><img src="file://${resolve(IN, file)}">`;
  const page = join(work, "page.html");
  writeFileSync(page, html);
  execFileSync(CHROME, ["--headless", "--no-sandbox", "--hide-scrollbars", "--force-device-scale-factor=1", "--allow-file-access-from-files", `--user-data-dir=${join(work, "profile")}`, `--window-size=${w},${h}`, `--screenshot=${resolve(OUT, `${name}.png`)}`, `file://${page}`], { stdio: "ignore" });
  console.log(name, w, h);
}
