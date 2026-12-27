// The knives, the eyes and the small effects.
import { INK } from "./fish.mjs";
import { flower } from "./scenes.mjs";

const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;

/** 132 x 350, the blade's centre is at 66,110. */
export function knife(style) {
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
  // The festival sabre: a gold curve with clouds, and a red tassel.
  return `<defs>${metal("#FFDD66", "#FFF9D2", "#E0A222")}${wood("#D23A30", "#8B171B")}</defs>
<path d="M66 316Q50 326 56 346M66 316Q66 330 66 349M66 316Q82 326 76 346" fill="none" stroke="#E4412B" stroke-width="6" stroke-linecap="round"/>
<path d="M88 6Q60 22 54 62Q48 108 54 160L50 214H84Q90 160 84 112Q78 60 88 6Z" fill="url(#bl)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M62 70Q57 120 61 188", 3.5, "#fff", 'opacity=".9"')}
${[84, 128, 172].map((y) => line(`M70 ${y}q8 -9 9 1q-2 6 -8 3`, 3, "#A8690F")).join("")}
<rect x="50" y="224" width="32" height="92" rx="13" fill="url(#ha)" stroke="${INK}" stroke-width="5"/>${line("M52 246L80 262M52 266L80 282M52 286L80 302", 4, "#FFD45A")}<path d="M34 214Q66 200 98 214Q94 232 66 230Q38 232 34 214Z" fill="#FFD45A" stroke="${INK}" stroke-width="4.5"/>`;
}

const spiral = (r) => { let d = "M0 0"; for (let i = 1; i <= 60; i++) { const t = i / 60, a = t * 4.6 * Math.PI; d += `L${(Math.cos(a) * r * t).toFixed(1)} ${(Math.sin(a) * r * t).toFixed(1)}`; } return d; };
const star = (r) => { let d = ""; for (let i = 0; i < 10; i++) { const a = (i * Math.PI) / 5 - Math.PI / 2, q = i % 2 ? r * 0.52 : r; d += `${i ? "L" : "M"}${Math.cos(a) * q} ${Math.sin(a) * q}`; } return d + "Z"; };

/** name: [width, height, svg around 0,0]. Eyes have a radius of 50. */
export const PARTS = {
  pupil: [64, 64, `<circle r="29" fill="#2A160E"/><circle r="29" fill="none" stroke="#7A4A2A" stroke-width="5"/><circle cx="9" cy="-10" r="9.5" fill="#fff"/><circle cx="-9" cy="11" r="4.5" fill="#fff" opacity=".8"/>`],
  eyeDizzy: [112, 112, `<circle r="50" fill="#fff" stroke="${INK}" stroke-width="7"/>${line(spiral(39), 8)}`],
  starYellow: [64, 64, `<path d="${star(26)}" fill="#FFD83D" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M-8 -4L-2 -13", 4, "#fff")}`],
  shadow: [256, 128, `<defs><radialGradient id="s"><stop offset="0" stop-color="#1B0D06" stop-opacity=".75"/><stop offset=".6" stop-color="#1B0D06" stop-opacity=".55"/><stop offset="1" stop-color="#1B0D06" stop-opacity="0"/></radialGradient></defs><ellipse rx="126" ry="62" fill="url(#s)"/>`],
  glow: [256, 256, `<defs><radialGradient id="s"><stop offset="0" stop-color="#fff"/><stop offset=".35" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle r="126" fill="url(#s)"/>`],
  smoke: [256, 256, `<defs><radialGradient id="s"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset=".5" stop-color="#fff" stop-opacity=".5"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><circle cx="-34" cy="14" r="84" fill="url(#s)"/><circle cx="38" cy="22" r="80" fill="url(#s)"/><circle cx="4" cy="-32" r="86" fill="url(#s)"/>`],
  mark: [28, 128, `<path d="M0 -60Q9 0 0 60Q-9 0 0 -60Z" fill="#5C3216" opacity=".85"/><path d="M4 -52Q12 0 4 52" fill="none" stroke="#FFE9BF" stroke-width="3" stroke-linecap="round" opacity=".8"/>`],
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
