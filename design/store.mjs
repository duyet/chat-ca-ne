// Draws the App Store pictures and the logo.
//
//   CHROME=/path/to/chrome FONT=/path/to/bungee/files OUT=folder node design/store.mjs [name filter]
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { INK, KINDS, body, defs, eye, tail } from "./fish.mjs";
import { PARTS, knife } from "./parts.mjs";
import { SCENES } from "./scenes.mjs";
import { EXTRAS, topping } from "./toppings.mjs";

const { CHROME, FONT, OUT } = process.env;
const filter = process.argv[2] ?? "";
mkdirSync(OUT, { recursive: true });
const font = (set) => `url(data:font/woff2;base64,${readFileSync(join(FONT, `bungee-${set}-400-normal.woff2`)).toString("base64")}) format("woff2")`;
const css = `@font-face{font-family:B;src:${font("latin")}}@font-face{font-family:B;src:${font("vietnamese")};unicode-range:U+0102-0103,U+0110-0111,U+0128-0129,U+0168-0169,U+01A0-01A1,U+01AF-01B0,U+0300-0301,U+0303-0304,U+0308-0309,U+0323,U+0329,U+1EA0-1EF9,U+20AB}`;

function shoot(name, svg, view, width, height, clear = false) {
  if (!name.includes(filter)) return;
  const page = join(tmpdir(), `store-${name}.html`);
  writeFileSync(page, `<!doctype html><meta charset="utf-8"><style>${css}body{margin:0;${clear ? "" : "background:#1F7F95"}}svg{display:block}</style><svg xmlns="http://www.w3.org/2000/svg" viewBox="${view}" width="${width}" height="${height}" preserveAspectRatio="xMidYMid slice">${svg}</svg>`);
  execFileSync(CHROME, ["--headless", "--no-sandbox", "--hide-scrollbars", "--force-device-scale-factor=1", ...(clear ? ["--default-background-color=00000000"] : []), "--virtual-time-budget=3000", `--window-size=${width},${height}`, `--screenshot=${join(OUT, `${name}.png`)}`, `file://${page}`], { stdio: "ignore", timeout: 120000 });
  console.log(name);
}

// The parts reuse ids such as "g", so every copy gets its own.
let copies = 0;
const own = (svg) => { const n = `-${++copies}`; return svg.replace(/\bid="([^"]+)"/g, `id="$1${n}"`).replace(/url\(#([^)]+)\)/g, `url(#$1${n})`); };
const at = (x, y, k, r, svg) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${k})">${own(svg)}</g>`;
const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;

/** A whole fish that looks at (lx, ly), from -1 to 1. */
const fish = (k, { lx = 0.3, ly = 0, wag = 10, brow = true, tongue = false } = {}) => {
  const { L } = KINDS[k], e = eye(k);
  return `${defs(k)}<g transform="translate(${-0.62 * L} 0) rotate(${wag})">${tail(k)}</g>${body(k)}<g transform="translate(${e.x + lx * e.r * 0.4} ${e.y + ly * e.r * 0.4}) scale(${e.r / 50})">${PARTS.pupil[2]}</g>${brow ? line(`M${e.x - 18} ${e.y - e.r - 5}L${e.x + 14} ${e.y - e.r}`, 7) : ""}`;
};
const blade = (style) => `<g transform="translate(-66 -110)">${knife(style)}</g>`;
const top = (kind) => topping(kind).svg;
const shadow = (x, y, rx, ry, o = 0.32) => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="#1B0D06" opacity="${o}"/>`;
const drop = (x, y, k, r) => `<path transform="translate(${x} ${y}) rotate(${r}) scale(${k})" d="M0 -17Q14 2 11 9Q6 18 0 18Q-6 18 -11 9Q-14 2 0 -17Z" fill="#CFF6F4" stroke="${INK}" stroke-width="3.4"/>`;
const burst = (x, y, r1, r2, n, c, w = 5) => { let d = ""; for (let i = 0; i < n * 2; i++) { const a = (i * Math.PI) / n - 0.2, q = i % 2 ? r1 : r2 * (i % 4 ? 0.8 : 1); d += `${i ? "L" : "M"}${(x + Math.cos(a) * q).toFixed(1)} ${(y + Math.sin(a) * q * 0.72).toFixed(1)}`; } return `<path d="${d}Z" fill="${c}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round"/>`; };
const speed = (cx, cy, r, a0, a1, c = "#fff", w = 9, o = 0.75) => line(`M${cx + r * Math.cos(a0)} ${cy + r * Math.sin(a0)}A${r} ${r} 0 0 1 ${cx + r * Math.cos(a1)} ${cy + r * Math.sin(a1)}`, w, c, `opacity="${o}"`);

/** The kitchen on the boat: 1600 x 738, the board in the middle. */
const boat = () => own(SCENES.river.backdrop()) + `<g transform="translate(80 66)">${own(SCENES.river.board())}</g>`;

/** The moment: the blade has just hit the board, and the fish is gone. Centred on 0,0. */
const chip = (x, y, k, r) => `<path transform="translate(${x} ${y}) rotate(${r}) scale(${k})" d="M-13 2L-4 -7L14 -3L5 6Z" fill="#FFE9BE" stroke="${INK}" stroke-width="3.4" stroke-linejoin="round"/>`;
const moment = () => `
${shadow(122, 132, 170, 26)}${shadow(-82, 40, 34, 150, 0.22)}
${burst(-104, -52, 62, 118, 11, "#FFF6DC", 4.5)}
${at(-104, -52, 0.98, -7, blade("thep"))}
${at(104, -30, 1.46, -24, fish("loc", { lx: -0.9, ly: 0.5, wag: 24 }))}
${speed(80, 170, 268, -1.98, -1.72)}${speed(80, 170, 292, -1.92, -1.76)}
${at(-226, 104, 1.0, -18, top("tomato"))}${at(8, 176, 0.85, 24, top("chilli"))}
${[[-206, -96, 1, 20], [-196, -8, 0.9, -40], [-150, -178, 0.8, 70], [-34, -170, 0.9, -15]].map((d) => chip(...d)).join("")}
${[[262, 70, 0.95, 40], [300, 10, 0.7, 70], [60, 86, 0.75, 20]].map((d) => drop(...d)).join("")}`;

// 21:9. Everything that matters is in the middle 1646 x 661 of 3840 x 1646.
const header = `${boat()}
<g transform="translate(800 361) scale(.84)">${moment()}</g>
<g transform="translate(1262 226) scale(-1 1)">${at(0, 0, 1, -8, fish("ro", { lx: 0.7, ly: 0.5 }))}</g><g transform="translate(1300 520) scale(-1 1)">${at(0, 0, 1.02, 10, fish("chep", { lx: 0.7, ly: -0.3 }))}</g>${at(338, 500, 0.95, -14, fish("tre", { lx: 0.7 }))}
${at(372, 236, 0.95, 10, top("lime"))}${at(500, 590, 0.9, 0, top("onion"))}${at(1080, 590, 0.9, 14, top("herbs"))}`;
shoot("header", header, "0 26 1600 686", 3840, 1646);

// 3:2, for search results until the real screenshots are in.
shoot("search-art", `<g transform="translate(-300 -20) scale(1.5)">${boat()}</g><g transform="translate(794 520) scale(1.29)">${moment()}</g>`, "0 0 1600 1067", 3840, 2560);

/** The name in two rows. The knife has cut the second row, and it slipped. */
const word = (t, y, size, c) => `<text x="0" y="${y}" font-family="B" font-size="${size}" text-anchor="middle" ${c}>${t}</text>`;
const thick = (t, y, size, top, low, id) => `<defs><linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1"><stop offset=".25" stop-color="${top}"/><stop offset=".95" stop-color="${low}"/></linearGradient></defs>${word(t, y + 14, size, `fill="${INK}" stroke="${INK}" stroke-width="44" stroke-linejoin="round"`)}${word(t, y, size, `fill="${INK}" stroke="${INK}" stroke-width="34" stroke-linejoin="round"`)}${word(t, y, size, `fill="url(#${id})" stroke="#FFF6DC" stroke-width="7" paint-order="stroke" stroke-linejoin="round"`)}`;
const logo = () => {
  const second = thick("LÌ ĐÒN", 330, 236, "#FFE27C", "#F39A24", "row2");
  // The cut runs down between the last two syllable parts.
  const cut = `<defs><clipPath id="left"><path d="M-900 -300H164L45 700H-900Z"/></clipPath><clipPath id="right"><path d="M900 -300H164L45 700H900Z"/></clipPath></defs><g transform="translate(-9 -6) rotate(-2)"><g clip-path="url(#left)">${second}</g></g><g transform="translate(11 10) rotate(2.2)"><g clip-path="url(#right)">${second}</g></g>`;
  return `${thick("CÁ LÓC", 40, 172, "#FFFFFF", "#BFEFEA", "row1")}${cut}`;
};
const logoFull = () => `${at(0, -166, 1.95, -7, fish("loc", { lx: 0.2, ly: 0.8, wag: 16 }))}${own(logo())}`;
shoot("logo", `<g transform="translate(545 340)">${logoFull()}</g>`, "0 0 1100 760", 2200, 1520, true);

// A wide picture with the name, for sharing and the GitHub page.
shoot("banner", `<g transform="translate(-40 -20) scale(1.2)">${boat()}</g><rect width="1600" height="840" fill="#0B3B48" opacity=".18"/><g transform="translate(500 420) scale(.8)">${own(logo())}</g><g transform="translate(1235 420) scale(1.12)">${moment()}</g>`, "0 0 1600 840", 2400, 1260);
