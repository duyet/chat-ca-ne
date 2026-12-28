// The knives, the eyes and the small effects.
import { INK } from "./fish.mjs";
import { flower } from "./scenes.mjs";

const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;

/** What three and five upgrades add to a knife. */
const TRIM = {
  thep: [
    `${line("M66 74q-9 12 0 24q9 -12 0 -24M66 112q-9 12 0 24q9 -12 0 -24M66 150q-9 12 0 24q9 -12 0 -24", 3.2, "#3E7FA6")}<rect x="44" y="206" width="44" height="24" rx="8" fill="#4FA3C7" stroke="${INK}" stroke-width="4.5"/>`,
    `${line("M54 46V210M78 46V210", 4, "#7FE3FF")}<path d="M66 206L80 218L66 232L52 218Z" fill="#7FE3FF" stroke="${INK}" stroke-width="4"/><path d="M59 211L66 206" stroke="#fff" stroke-width="3"/><path d="M50 334Q30 340 34 318M82 334Q102 340 98 318" fill="none" stroke="#4FA3C7" stroke-width="7" stroke-linecap="round"/>`,
  ],
  tre: [
    `${line("M50 190Q58 168 50 150Q66 156 62 132Q80 146 72 168Q86 160 84 142Q96 168 86 190", 4, "#D8562B")}<rect x="40" y="206" width="52" height="24" rx="8" fill="#D8562B" stroke="${INK}" stroke-width="4.5"/>`,
    `<path d="M50 190Q58 168 50 150Q66 156 62 132Q80 146 72 168Q86 160 84 142Q96 168 86 190Z" fill="#FFB03B" stroke="#D8562B" stroke-width="4" stroke-linejoin="round"/>${line("M42 34V182", 5, "#FFB03B")}<path d="M44 240L88 262M44 262L88 240M44 284L88 306M44 306L88 284" stroke="#D8562B" stroke-width="6" stroke-linecap="round"/><circle cx="86" cy="36" r="11" fill="#FFB03B" stroke="${INK}" stroke-width="4"/>`,
  ],
  vang: [
    `<circle cx="66" cy="222" r="10" fill="#3FBF7F" stroke="${INK}" stroke-width="4"/><circle cx="63" cy="219" r="3" fill="#fff"/>${line("M80 40Q74 80 79 120", 4, "#fff")}`,
    `${[70, 110, 150, 188].map((y) => `<circle cx="${y < 100 ? 68 : 67}" cy="${y}" r="6" fill="#E4412B" stroke="${INK}" stroke-width="3"/>`).join("")}<path d="M34 222Q14 212 12 190Q32 192 42 210M98 222Q118 212 120 190Q100 192 90 210" fill="#FFF3B0" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>`,
  ],
  kho: [
    `<path d="M40 208H92V228H40Z" fill="#E4412B" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>${line("M50 212V224M62 212V224M74 212V224M86 212V224", 3, "#FFD45A")}`,
    `${line("M66 30V196", 4, "#FFE27A")}${[60, 100, 140, 178].map((y) => line(`M46 ${y + 10}L66 ${y}L86 ${y + 10}`, 4, "#FFE27A")).join("")}<path d="M40 218Q18 206 16 182Q38 186 46 206M92 218Q114 206 116 182Q94 186 86 206" fill="#D92B1E" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>`,
  ],
};

/** 132 x 350, the blade's centre is at 66,110. `grade` is 0, 1 or 2. */
export const knife = (style, grade = 0) => plain(style) + TRIM[style].slice(0, grade).join("");

function plain(style) {
  const metal = (b, a, d) => `<linearGradient id="bl"><stop offset="0" stop-color="${b}"/><stop offset=".28" stop-color="${a}"/><stop offset=".5" stop-color="${b}"/><stop offset=".52" stop-color="${d}"/><stop offset="1" stop-color="${d}"/></linearGradient>`;
  const wood = (a, b) => `<linearGradient id="ha"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`;
  const ring = (c, w = 40) => `<rect x="${66 - w / 2}" y="208" width="${w}" height="20" rx="7" fill="${c}" stroke="${INK}" stroke-width="4.5"/>`;
  // The home knife: slim and pointed.
  if (style === "thep") return `<defs>${metal("#C9D6DE", "#FFFFFF", "#8499A6")}${wood("#8A4F2B", "#5F3219")}</defs>
<path d="M66 6Q80 16 80 46V214H52V46Q52 16 66 6Z" fill="url(#bl)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M59 52V190", 3.5, "#fff", 'opacity=".9"')}
<rect x="49" y="224" width="34" height="118" rx="16" fill="url(#ha)" stroke="${INK}" stroke-width="5"/>${[250, 282, 314].map((y) => `<circle cx="66" cy="${y}" r="4.6" fill="#E0AC48" stroke="${INK}" stroke-width="2"/>`).join("")}${ring("#E0AC48")}`;
  // The market cleaver: a wide blade on a bamboo handle.
  if (style === "tre") return `<defs><linearGradient id="bl"><stop offset="0" stop-color="#F4FBFF"/><stop offset=".16" stop-color="#F4FBFF"/><stop offset=".18" stop-color="#B7C6CD"/><stop offset=".8" stop-color="#92A4AD"/><stop offset="1" stop-color="#6E808A"/></linearGradient>${wood("#E6D06C", "#A3882F")}</defs>
<path d="M36 26Q34 12 48 12L90 16Q102 17 102 30V190Q102 206 88 206H50Q38 206 38 192Z" fill="url(#bl)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/><circle cx="86" cy="36" r="7.5" fill="#5B4632" stroke="${INK}" stroke-width="3.5"/>${line("M60 60V180", 4, "#fff", 'opacity=".45"')}${line("M92 70V176", 3, "#5C6E78", 'opacity=".6"')}
<rect x="48" y="222" width="36" height="120" rx="12" fill="url(#ha)" stroke="${INK}" stroke-width="5"/>${[252, 284, 316].map((y) => line(`M50 ${y}Q66 ${y + 7} 82 ${y}`, 5, "#8A7022")).join("")}<path d="M84 270q20 -14 26 4q-14 10 -26 2Z" fill="#7DB34A" stroke="${INK}" stroke-width="3.5"/>${ring("#7FA63B", 46)}`;
  // A dried fish: flat, stiff and salty. Its tail is the handle.
  if (style === "kho") return `<defs><linearGradient id="bl"><stop offset="0" stop-color="#E9B66A"/><stop offset=".5" stop-color="#C98A3C"/><stop offset="1" stop-color="#8E5722"/></linearGradient></defs>
<path d="M66 4Q92 22 96 78Q98 150 82 214Q78 250 80 276L104 338Q66 322 28 338L52 276Q54 250 50 214Q34 150 36 78Q40 22 66 4Z" fill="url(#bl)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
<path d="M96 96L112 120L95 144M36 96L20 120L37 144" fill="#A9682A" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>
${line("M66 74V262", 4, "#7A4718")}${[92, 114, 136, 158, 180].map((y) => line(`M47 ${y + 9}L66 ${y}L85 ${y + 9}`, 3.4, "#7A4718", 'opacity=".75"')).join("")}${line("M40 60Q66 76 92 60", 4, "#7A4718")}
${line("M50 34L60 44M60 34L50 44", 4.5)}${line("M58 16Q66 22 74 16", 3.5)}${line("M44 324L56 290M66 318V288M88 324L76 290", 3.4, "#7A4718")}${[[78, 50], [56, 128], [80, 168], [58, 200], [74, 238]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="2.6" fill="#fff" opacity=".9"/>`).join("")}`;
  // The festival sabre: a gold curve with clouds, and a red tassel.
  return `<defs>${metal("#FFDD66", "#FFF9D2", "#E0A222")}${wood("#D23A30", "#8B171B")}</defs>
<path d="M66 316Q50 326 56 346M66 316Q66 330 66 349M66 316Q82 326 76 346" fill="none" stroke="#E4412B" stroke-width="6" stroke-linecap="round"/>
<path d="M88 6Q60 22 54 62Q48 108 54 160L50 214H84Q90 160 84 112Q78 60 88 6Z" fill="url(#bl)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M62 70Q57 120 61 188", 3.5, "#fff", 'opacity=".9"')}
${[84, 128, 172].map((y) => line(`M70 ${y}q8 -9 9 1q-2 6 -8 3`, 3, "#A8690F")).join("")}
<rect x="50" y="224" width="32" height="92" rx="13" fill="url(#ha)" stroke="${INK}" stroke-width="5"/>${line("M52 246L80 262M52 266L80 282M52 286L80 302", 4, "#FFD45A")}<path d="M34 214Q66 200 98 214Q94 232 66 230Q38 232 34 214Z" fill="#FFD45A" stroke="${INK}" stroke-width="4.5"/>`;
}

const spiral = (r) => { let d = "M0 0"; for (let i = 1; i <= 60; i++) { const t = i / 60, a = t * 4.6 * Math.PI; d += `L${(Math.cos(a) * r * t).toFixed(1)} ${(Math.sin(a) * r * t).toFixed(1)}`; } return d; };
const star = (r) => { let d = ""; for (let i = 0; i < 10; i++) { const a = (i * Math.PI) / 5 - Math.PI / 2, q = i % 2 ? r * 0.52 : r; d += `${i ? "L" : "M"}${Math.cos(a) * q} ${Math.sin(a) * q}`; } return d + "Z"; };
/** An uneven star: long and short rays in turn. */
const burst = (r, q, n, seed) => { let d = ""; for (let i = 0; i < 2 * n; i++) { const a = (i * Math.PI) / n - 1.3 + (i % 2 ? 0 : 0.09 * Math.sin(i * seed)), k = i % 2 ? q : r * (i % 4 ? 0.74 : 1); d += `${i ? "L" : "M"}${(Math.cos(a) * k).toFixed(1)} ${(Math.sin(a) * k).toFixed(1)}`; } return d + "Z"; };

/** The fish's own kitchen knife: too small, and proud of its bow. The handle is at the left. */
const parryHandle = `<path d="M-24 -11Q-48 -15 -62 -12Q-72 -9 -72 0Q-72 9 -62 12Q-48 15 -24 11Z" fill="url(#ph)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${[[-60, 2], [-48, -3], [-38, 5]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="3.2" fill="#fff"/>`).join("")}${line("M-62 -7Q-50 -9 -34 -7", 3, "#fff", 'opacity=".7"')}
<path d="M-20 -2Q-34 -26 -38 -12Q-40 -2 -20 -2ZM-20 -2Q-8 -27 -3 -13Q0 -2 -20 -2Z" fill="#FF7FA8" stroke="${INK}" stroke-width="4" stroke-linejoin="round" transform="translate(0 2)"/><path d="M-22 2L-30 20L-22 17L-17 22L-17 2Z" fill="#FF7FA8" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/><circle cx="-20" cy="0" r="6" fill="#FFB3CB" stroke="${INK}" stroke-width="4"/>`;
const parryDefs = `<defs><linearGradient id="ph" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6FD8CF"/><stop offset="1" stop-color="#1F8F8D"/></linearGradient><linearGradient id="pb" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".55" stop-color="#DCE8EE"/><stop offset=".6" stop-color="#A9BCC7"/><stop offset="1" stop-color="#8FA5B1"/></linearGradient></defs>`;
const parryBlade = (d, x = "") => `<path d="${d}" fill="url(#pb)" stroke="${INK}" stroke-width="5" stroke-linejoin="round" ${x}/>`;

/** name: [width, height, svg around 0,0]. Eyes have a radius of 50. */
export const PARTS = {
  pupil: [64, 64, `<circle r="29" fill="#2A160E"/><circle r="29" fill="none" stroke="#7A4A2A" stroke-width="5"/><circle cx="9" cy="-10" r="9.5" fill="#fff"/><circle cx="-9" cy="11" r="4.5" fill="#fff" opacity=".8"/>`],
  eyeDizzy: [112, 112, `<circle r="50" fill="#fff" stroke="${INK}" stroke-width="7"/>${line(spiral(39), 8)}`],
  starYellow: [64, 64, `<path d="${star(26)}" fill="#FFD83D" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M-8 -4L-2 -13", 4, "#fff")}`],
  shadow: [256, 128, `<defs><radialGradient id="s"><stop offset="0" stop-color="#1B0D06" stop-opacity=".75"/><stop offset=".6" stop-color="#1B0D06" stop-opacity=".55"/><stop offset="1" stop-color="#1B0D06" stop-opacity="0"/></radialGradient></defs><ellipse rx="126" ry="62" fill="url(#s)"/>`],
  glow: [256, 256, `<defs><radialGradient id="s"><stop offset="0" stop-color="#fff"/><stop offset=".35" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle r="126" fill="url(#s)"/>`],
  smoke: [256, 256, `<defs><radialGradient id="s"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset=".5" stop-color="#fff" stop-opacity=".5"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle cx="-34" cy="14" r="84" fill="url(#s)"/><circle cx="38" cy="22" r="80" fill="url(#s)"/><circle cx="4" cy="-32" r="86" fill="url(#s)"/>`],
  scale: [36, 36, `<path d="M-13 -6Q0 -18 13 -6Q15 12 0 15Q-15 12 -13 -6Z" fill="#fff" stroke="${INK}" stroke-width="3"/><path d="M-6 -4Q0 -9 6 -4" fill="none" stroke="#0003" stroke-width="3" stroke-linecap="round"/>`],
  petal: [36, 36, `<path d="M0 15Q-15 0 -8 -13Q0 -19 8 -13Q15 0 0 15Z" fill="#FFD23C" stroke="#D98E14" stroke-width="2.4"/>`],
  flower: [72, 72, flower()],
  ripple: [128, 40, line("M-54 4Q-40 -12 -26 4T2 4T30 4T54 2", 6, "#DDF8F4")],
  bulb: [64, 96, `<path d="M0 -46V-24" stroke="#191230" stroke-width="7"/><rect x="-11" y="-30" width="22" height="18" rx="5" fill="#3A3350" stroke="${INK}" stroke-width="4"/><path d="M-12 -12Q-26 4 -18 22Q0 40 18 22Q26 4 12 -12Z" fill="#FFE27C" stroke="${INK}" stroke-width="4"/><path d="M-9 2Q-10 14 -2 20" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`],
  ring: [160, 160, `<circle r="68" fill="none" stroke="#fff" stroke-width="13"/>`],
  /* The middle line to chop, lit while the fish is dizzy. */
  line: [256, 40, `<defs><linearGradient id="s"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".16" stop-color="#fff"/><stop offset=".84" stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs><rect x="-128" y="-9" width="256" height="18" rx="9" fill="url(#s)"/>`],
  aim: [48, 48, `<circle r="13" fill="#E4412B" stroke="#fff" stroke-width="5"/><circle r="17.5" fill="none" stroke="${INK}" stroke-width="3"/>`],
  /* A pointing hand; the finger tip is at 0,-64. */
  hand: [128, 160, `<g stroke="${INK}" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"><path d="M-13 -50Q-13 -66 1 -66Q15 -66 15 -50V-6Q17 -18 29 -15Q38 -12 37 0Q42 -9 51 -4Q57 0 56 12V34Q56 70 14 72Q-14 72 -30 44L-50 14Q-56 2 -45 -3Q-36 -6 -28 4L-13 20Z" fill="#FFE0BD"/><path d="M15 -4V14M37 2V18" fill="none"/></g><path d="M-6 -52Q-5 -59 2 -59" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round"/>`],
  "parry-knife": [150, 60, `${parryDefs}${parryBlade("M-22 -13H40Q66 -12 70 3Q58 14 34 14H-22Z")}${line("M-2 -7H40", 3.4, "#fff")}<g transform="translate(34 1) rotate(-8)"><circle r="9" fill="#FFD83D" stroke="${INK}" stroke-width="3"/><path d="M-3.4 -2.6V-1.6M3.4 -2.6V-1.6M-4 2.4Q0 6 4 2.4" fill="none" stroke="${INK}" stroke-width="2.4" stroke-linecap="round"/></g>${parryHandle}`],
  "parry-broken": [150, 60, `${parryDefs}${parryBlade("M-22 -13H-6Q8 -13 17 -27L20 -16L30 -16L25 -6L35 0Q18 4 6 14H-22Z")}${line("M-2 -7Q7 -8 13 -14", 3.2, "#fff")}${line("M37 -22L43 -27M42 -9L52 -12M41 6L50 10", 4, "#FFD83D")}${parryHandle}`],
  "parry-shard": [60, 40, `${parryDefs}${parryBlade("M-23 -13H-2Q21 -12 25 3Q14 14 -8 14H-20L-25 7L-17 1L-26 -5Z")}<g transform="translate(-1 1) rotate(14)"><circle r="8.6" fill="#FFD83D" stroke="${INK}" stroke-width="3"/><path d="M-3.4 -2.6V-1.6M3.4 -2.6V-1.6" fill="none" stroke="${INK}" stroke-width="2.4" stroke-linecap="round"/><circle cy="3" r="1.9" fill="${INK}"/></g>`],
  clang: [160, 160, `<path d="${burst(76, 33, 12, 5)}" fill="#FFB52E" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/><path d="${burst(60, 28, 12, 5)}" fill="#FFE34D"/><path d="${burst(38, 18, 12, 5)}" fill="#fff"/>${[[59, -33, 8], [33, 59, 7], [-59, 34, 8], [-34, -59, 7]].map(([x, y, r]) => `<path d="M${x} ${y - r}L${x + r * 0.35} ${y - r * 0.35}L${x + r} ${y}L${x + r * 0.35} ${y + r * 0.35}L${x} ${y + r}L${x - r * 0.35} ${y + r * 0.35}L${x - r} ${y}L${x - r * 0.35} ${y - r * 0.35}Z" fill="#FFF6B8" stroke="${INK}" stroke-width="3" stroke-linejoin="round"/>`).join("")}`],
};

/** The app icon: the cá lóc has just slipped past the knife. */
export function icon(fishSvg) {
  return `<defs><radialGradient id="bg" cx=".45" cy=".35" r=".9"><stop offset="0" stop-color="#4CC3BC"/><stop offset="1" stop-color="#136A72"/></radialGradient><linearGradient id="wd" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F9D79A"/><stop offset="1" stop-color="#DDA25C"/></linearGradient></defs>
<rect width="1024" height="1024" fill="url(#bg)"/>
${Array.from({ length: 14 }, (_, i) => `<path d="M430 470L${430 + 1400 * Math.cos((i * Math.PI) / 7)} ${470 + 1400 * Math.sin((i * Math.PI) / 7)}L${430 + 1400 * Math.cos((i * Math.PI) / 7 + 0.22)} ${470 + 1400 * Math.sin((i * Math.PI) / 7 + 0.22)}Z" fill="#fff" opacity=".1"/>`).join("")}
<path d="M-40 790Q512 700 1064 790V1080H-40Z" fill="#9C6532"/><path d="M-40 750Q512 660 1064 750V985Q512 1010 -40 985Z" fill="url(#wd)" stroke="${INK}" stroke-width="16"/>
${line("M20 830Q320 780 560 802T1010 822M10 915Q360 875 640 905T1010 900", 9, "#C98A48", 'opacity=".8"')}
<ellipse cx="400" cy="840" rx="300" ry="42" fill="${INK}" opacity=".3"/>
<g transform="translate(890 330) rotate(10) scale(2.35)"><g transform="translate(-66 -110)">${knife("thep")}</g></g>
<g transform="translate(400 520) rotate(-24) scale(3.3)">${fishSvg}</g>`;
}
