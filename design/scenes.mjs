// Five places to cook. Each has a backdrop and a board (1440 x 600, the playing
// area is the middle 1000 x 460). A phone shows the backdrop from y 0 to 738. It
// goes from -431 to 1169, so an iPad shows more of the kitchen above and below.
import { INK } from "./fish.mjs";

const line = (d, w, c, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const blur = (id, s) => `<filter id="${id}" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="${s}"/></filter>`;
/** Wood grain from stretched noise. */
const grain = (id, fx, fy, color, strength, seed = 3) => {
  const [r, g, b] = [1, 3, 5].map((i) => (parseInt(color.slice(i, i + 2), 16) / 255).toFixed(3));
  return `<filter id="${id}" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency="${fx} ${fy}" numOctaves="4" seed="${seed}"/><feColorMatrix values="0 0 0 0 ${r} 0 0 0 0 ${g} 0 0 0 0 ${b} ${strength} 0 0 0 ${(-strength * 0.42).toFixed(2)}"/><feComposite in2="SourceGraphic" operator="in"/></filter>`;
};
const rand = (seed) => () => ((seed = (seed * 16807) % 2147483647) - 1) / 2147483646;

// MARK: Props. Each is drawn around 0,0.

const shadow = (rx, ry, dy = 8) => `<ellipse cx="4" cy="${dy}" rx="${rx}" ry="${ry}" fill="#000" opacity=".28" filter="url(#b6)"/>`;
const at = (x, y, s, r = 0, k = 1) => `<g transform="translate(${x} ${y}) rotate(${r}) scale(${k})">${s}</g>`;
const lime = () => {
  let s = shadow(44, 42) + `<circle r="42" fill="#5E9A2B" stroke="${INK}" stroke-width="4"/><circle r="36" fill="#F0F8CC"/>`;
  for (let i = 0; i < 8; i++) s += `<path d="M0 -5L12 -30Q0 -36 -12 -30Z" fill="#B9DD55" stroke="#DDF08F" stroke-width="2" transform="rotate(${i * 45})"/>`;
  return s + line("M-26 -14Q-18 -28 -4 -31", 5, "#fff", 'opacity=".7"');
};
const chili = (c = "#E4412B", d = "#A82318") => `<g>${shadow(44, 12, 12)}<path d="M-52 10Q-10 -26 40 -14Q56 0 40 13Q-8 20 -52 10Z" fill="${c}" stroke="${INK}" stroke-width="4"/><path d="M-40 9Q0 14 40 8Q30 14 -8 16Z" fill="${d}" opacity=".7"/>${line("M-8 -9Q12 -14 30 -8", 5, "#fff", 'opacity=".65"')}${line("M46 -2Q62 -2 66 -16", 8, INK)}${line("M46 -2Q62 -2 66 -16", 4.5, "#5FA13A")}</g>`;
const bowl = (soup, bits, rim = "#3E7CB8") => `${shadow(62, 60, 10)}<circle r="60" fill="#fff" stroke="${INK}" stroke-width="4.5"/><circle r="52" fill="none" stroke="${rim}" stroke-width="5" stroke-dasharray="14 7"/><circle r="43" fill="${soup}" stroke="#0003" stroke-width="3"/>${bits}<path d="M-28 -22Q-16 -36 4 -36" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity=".55"/>`;
const bits = (n, seed, cs) => { const r = rand(seed); let s = ""; for (let i = 0; i < n; i++) { const a = r() * 6.28, d = r() * 32; s += `<ellipse cx="${Math.cos(a) * d}" cy="${Math.sin(a) * d}" rx="5" ry="3.4" fill="${cs[i % cs.length]}" transform="rotate(${r() * 90})"/>`; } return s; };
const herb = (c = "#5FAE3E", d = "#3F8328") => { let s = shadow(30, 60, 8) + line("M0 70Q8 10 0 -62", 6, d); for (const [y, a, k] of [[44, 1, 1], [18, -1, 1.1], [-8, 1, 1], [-30, -1, 0.9], [-50, 1, 0.75]]) s += `<path d="M2 ${y}Q${a * 14} ${y - 34 * k} ${a * 46 * k} ${y - 26 * k}Q${a * 34 * k} ${y + 6} 2 ${y}Z" fill="${c}" stroke="${INK}" stroke-width="3.5" stroke-linejoin="round"/>`; return s; };
const onion = () => shadow(20, 80, 8) + line("M-6 80Q-14 0 6 -86", 17, INK) + line("M-6 80Q-14 0 6 -86", 11, "#5BA83F") + line("M8 84Q18 6 -2 -70", 17, INK) + line("M8 84Q18 6 -2 -70", 11, "#7CC255") + `<circle cx="-6" cy="82" r="11" fill="#fff" stroke="${INK}" stroke-width="3.5"/><circle cx="10" cy="87" r="11" fill="#fff" stroke="${INK}" stroke-width="3.5"/>`;
const garlic = () => shadow(26, 22) + `<path d="M0 -34Q6 -18 22 -8Q34 16 0 24Q-34 16 -22 -8Q-6 -18 0 -34Z" fill="#FFF7EC" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>` + line("M0 -20Q-12 0 -6 20M0 -20Q12 0 6 20", 3, "#D9B9C8");
const pineapple = () => { let s = shadow(44, 60, 10); for (const [a, c] of [[-34, "#3F8A35"], [34, "#3F8A35"], [-16, "#56A845"], [16, "#56A845"], [0, "#73C259"]]) s += `<path d="M-9 -44Q-6 -90 0 -104Q6 -90 9 -44Z" fill="${c}" stroke="${INK}" stroke-width="3.5" transform="rotate(${a} 0 -44)"/>`; s += `<ellipse cy="10" rx="42" ry="58" fill="#F5B52E" stroke="${INK}" stroke-width="4.5"/><clipPath id="pa"><ellipse cy="10" rx="40" ry="56"/></clipPath><g clip-path="url(#pa)">`; for (let i = -8; i < 9; i++) s += line(`M${i * 17 - 60} -60L${i * 17 + 60} 80M${i * 17 + 60} -60L${i * 17 - 60} 80`, 3, "#C97F16"); return s + `<ellipse cx="-14" cy="-8" rx="10" ry="24" fill="#fff" opacity=".25"/></g>`; };
const melon = () => `${shadow(60, 34, 14)}<path d="M-64 -8A64 58 0 0 0 64 -8Z" fill="#3E9A45" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/><path d="M-54 -8A54 47 0 0 0 54 -8Z" fill="#F4FBE0"/><path d="M-48 -8A48 41 0 0 0 48 -8Z" fill="#F2504B"/>${[[-28, 4], [-10, 14], [10, 6], [28, 8], [2, 24]].map(([x, y]) => `<ellipse cx="${x}" cy="${y}" rx="3" ry="5" fill="${INK}"/>`).join("")}`;
const lotusLeaf = () => `<circle r="50" fill="#4E9E52" stroke="#2D6B45" stroke-width="4"/><path d="M0 0L50 -16A52 52 0 0 1 50 14Z" fill="#2F8EA0"/>${[0, 50, 100, 150, 200, 250, 300].map((a) => line("M0 0L-36 0", 2.5, "#7DC46F", `transform="rotate(${a})"`)).join("")}`;
const lotus = () => { let s = ""; for (const [a, c] of [[-60, "#F58AB0"], [60, "#F58AB0"], [-32, "#FBB3CB"], [32, "#FBB3CB"], [0, "#FFD8E4"]]) s += `<path d="M0 14Q-20 -16 0 -44Q20 -16 0 14Z" fill="${c}" stroke="${INK}" stroke-width="3.5" transform="rotate(${a} 0 14)"/>`; return s; };
const hat = () => `${shadow(76, 66, 12)}<circle r="70" fill="#F3DB97" stroke="${INK}" stroke-width="4.5"/>${[58, 45, 32, 19].map((r) => `<circle r="${r}" fill="none" stroke="#C9A256" stroke-width="2.6"/>`).join("")}${Array.from({ length: 16 }, (_, i) => line("M0 0L68 0", 1.3, "#C9A256", `transform="rotate(${i * 22.5})"`)).join("")}<path d="M0 0L-62 -32A70 70 0 0 1 32 -62Z" fill="#fff" opacity=".28"/><circle r="6" fill="#C9A256"/>`;
const grill = () => { let s = `${shadow(74, 74, 12)}<circle r="72" fill="#5B5561" stroke="${INK}" stroke-width="5"/><circle r="60" fill="#2A1E26"/><circle r="56" fill="url(#ember)"/>`; const r = rand(9); for (let i = 0; i < 15; i++) { const a = r() * 6.28, d = r() * 42; s += `<circle cx="${Math.cos(a) * d}" cy="${Math.sin(a) * d}" r="${8 + r() * 7}" fill="${i % 3 ? "#3A2730" : "#FF7A2E"}" opacity="${i % 3 ? 0.9 : 0.75}"/>`; } for (let i = -4; i <= 4; i++) s += line(`M${i * 13} ${-Math.sqrt(3400 - (i * 13) ** 2)}V${Math.sqrt(3400 - (i * 13) ** 2)}`, 4, "#A7A3AD"); return s; };
const skewer = (c) => `${shadow(56, 12, 10)}${line("M-84 0H84", 6, "#D9B77C")}${[-44, -14, 16, 46].map((x, i) => `<rect x="${x - 14}" y="-15" width="28" height="30" rx="11" fill="${i % 2 ? c : "#C9682B"}" stroke="${INK}" stroke-width="4"/>${line(`M${x - 6} -7h9`, 3.5, "#fff", 'opacity=".5"')}`).join("")}`;
const beer = () => `${shadow(38, 38)}<circle r="36" fill="#E9F6FA" stroke="${INK}" stroke-width="4.5"/><circle r="28" fill="#F4B63A"/><path d="M-26 -4Q-18 -28 6 -26Q28 -18 25 4Q12 -6 2 4Q-12 -8 -26 -4Z" fill="#FFF9E8"/>`;
const chung = () => `${shadow(60, 56, 10)}<rect x="-54" y="-54" width="108" height="108" rx="12" fill="#3F8F43" stroke="${INK}" stroke-width="4.5"/><path d="M-54 -20L20 -54M-54 22L54 -30M-30 54L54 14" stroke="#2D6F35" stroke-width="4" opacity=".7"/>${line("M-54 -18H54M-54 18H54M-18 -54V54M18 -54V54", 6, "#F2DEA6")}<path d="M-46 -46H-10L-46 -14Z" fill="#fff" opacity=".18"/>`;
const envelope = () => `${shadow(36, 48, 8)}<rect x="-32" y="-46" width="64" height="92" rx="7" fill="#DB2B27" stroke="${INK}" stroke-width="4"/><path d="M-32 -40Q0 -6 32 -40" fill="#B81D1F" stroke="${INK}" stroke-width="3"/><circle cy="12" r="17" fill="#F9C846" stroke="#B37A12" stroke-width="2.5"/><path d="M0 1Q7 5 4 11Q12 9 11 16Q5 21 0 16Q-5 21 -11 16Q-12 9 -4 11Q-7 5 0 1Z" fill="#DB2B27"/>`;
export const flower = (c = "#FFCF33", d = "#F09E12") => `${[0, 72, 144, 216, 288].map((a) => `<path d="M0 0Q-15 -13 -9 -25Q0 -33 9 -25Q15 -13 0 0Z" fill="${c}" stroke="${INK}" stroke-width="2.4" transform="rotate(${a})"/>`).join("")}<circle r="6.5" fill="${d}"/>${[0, 60, 120, 180, 240, 300].map((a) => `<circle cx="${Math.cos((a * Math.PI) / 180) * 10}" cy="${Math.sin((a * Math.PI) / 180) * 10}" r="2" fill="#B4451A"/>`).join("")}`;
const branch = () => line("M-150 60Q-60 40 -20 -20T110 -110M-20 -20Q40 -10 90 20M-70 32Q-60 -20 -90 -60M50 -66Q90 -60 130 -40", 15, INK) + line("M-150 60Q-60 40 -20 -20T110 -110M-20 -20Q40 -10 90 20M-70 32Q-60 -20 -90 -60M50 -66Q90 -60 130 -40", 8, "#7A4A2C") + [[110, -112, 1.15], [88, 22, 1.1], [-90, -62, 1.1], [128, -40, 0.95], [40, -52, 1], [-22, -22, 1.1], [-62, 28, 0.9], [44, 0, 0.8], [70, -84, 0.75]].map(([x, y, k], i) => at(x, y, flower(), i * 25, k)).join("") + [[-50, -8], [10, 16], [96, -70], [-104, 40]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="7" fill="#E9A51C" stroke="${INK}" stroke-width="2.4"/>`).join("");
const pan = () => `${shadow(82, 78, 14)}${line("M56 56L128 128", 25, INK)}${line("M56 56L128 128", 16, "#4A4650")}<circle r="76" fill="#6E6A76" stroke="${INK}" stroke-width="5"/><circle r="62" fill="#35313C"/><path d="M-48 -22A52 52 0 0 1 0 -52" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" opacity=".3"/>`;
const plate = () => `${shadow(66, 64, 10)}<circle r="64" fill="#fff" stroke="${INK}" stroke-width="4.5"/><circle r="46" fill="#F4F1EA" stroke="#DAD4C6" stroke-width="3"/><circle r="55" fill="none" stroke="#D7A93E" stroke-width="3"/>`;
const mint = () => at(0, 0, herb("#49A35B", "#2C7340"), 0, 0.6);
const ticket = () => `<g><rect x="-22" y="0" width="44" height="62" rx="3" fill="#FFF8E6" stroke="${INK}" stroke-width="3"/>${line("M-13 16H13M-13 27H6M-13 38H11", 3.4, "#9C8B76")}<rect x="-6" y="-8" width="12" height="14" rx="3" fill="#E4412B" stroke="${INK}" stroke-width="2.6"/></g>`;

const plank = (y, c, d) => `<rect x="120" y="${y + 22}" width="1360" height="26" fill="#000" opacity=".22" filter="url(#b6)"/><rect x="120" y="${y}" width="1360" height="30" rx="8" fill="${c}" stroke="${INK}" stroke-width="5"/><rect x="126" y="${y + 18}" width="1348" height="9" rx="4" fill="${d}" opacity=".7"/>`;
const lantern = () => `<path d="M-44 0Q-44 -48 0 -50Q44 -48 44 0Q44 48 0 50Q-44 48 -44 0Z" fill="#E4412B" stroke="${INK}" stroke-width="5"/><path d="M-20 -46Q-34 0 -20 46M20 -46Q34 0 20 46M0 -50V50" fill="none" stroke="#FFB347" stroke-width="4" opacity=".8"/><rect x="-20" y="-60" width="40" height="13" rx="4" fill="#F6B93B" stroke="${INK}" stroke-width="4"/><rect x="-20" y="47" width="40" height="13" rx="4" fill="#F6B93B" stroke="${INK}" stroke-width="4"/>${line("M-8 62V88M0 62V94M8 62V88", 4, "#F6B93B")}`;

// MARK: Boards

function board({ light, dark, edge, grainColor, r = 34, props, strength = 1.5, planks = true, extra = "", top = "" }) {
  const X = 140, Y = 70, W = 1000, H = 460;
  let seams = "";
  if (planks) for (const y of [0.25, 0.5, 0.75]) seams += line(`M${X + 6} ${Y + H * y}H${X + W - 6}`, 3, dark, 'opacity=".55"') + line(`M${X + 6} ${Y + H * y + 3}H${X + W - 6}`, 2, "#fff", 'opacity=".3"');
  return `<defs>${blur("b6", 6)}${blur("b14", 14)}${grain("g", 0.0035, 0.09, grainColor, strength)}
<radialGradient id="ember"><stop offset="0" stop-color="#FFC64A"/><stop offset=".55" stop-color="#F0561F"/><stop offset="1" stop-color="#5A1A18"/></radialGradient>
<linearGradient id="w" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="${light}"/><stop offset="1" stop-color="${dark}"/></linearGradient>
<radialGradient id="mid" cx=".5" cy=".42" r=".62"><stop offset="0" stop-color="#fff" stop-opacity=".34"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<clipPath id="c"><rect x="${X}" y="${Y}" width="${W}" height="${H}" rx="${r}"/></clipPath></defs>
<rect x="${X - 2}" y="${Y + 14}" width="${W + 4}" height="${H + 8}" rx="${r}" fill="#000" opacity=".45" filter="url(#b14)"/>
<rect x="${X}" y="${Y + 12}" width="${W}" height="${H}" rx="${r}" fill="${edge}" stroke="${INK}" stroke-width="5"/>
<rect x="${X}" y="${Y}" width="${W}" height="${H}" rx="${r}" fill="url(#w)"/>
<g clip-path="url(#c)"><rect x="${X}" y="${Y}" width="${W}" height="${H}" fill="#000" filter="url(#g)"/>${seams}${extra}<rect x="${X}" y="${Y}" width="${W}" height="${H}" fill="url(#mid)"/></g>
<rect x="${X + 9}" y="${Y + 9}" width="${W - 18}" height="${H - 18}" rx="${r - 8}" fill="none" stroke="#fff" stroke-width="3" opacity=".4"/>
<rect x="${X}" y="${Y}" width="${W}" height="${H}" rx="${r}" fill="none" stroke="${INK}" stroke-width="5"/>${top}${props}`;
}
/** Puddles of cooking oil for the slippery levels. */
export const oil = () => {
  const p = (x, y, rx, ry, a) => `<g transform="translate(${x} ${y}) rotate(${a})"><path d="M${-rx} 0Q${-rx} ${-ry} ${-rx * 0.2} ${-ry * 0.86}T${rx * 0.7} ${-ry * 0.6}T${rx} ${ry * 0.2}T${rx * 0.2} ${ry}T${-rx} 0Z" fill="#F0B81E" fill-opacity=".5" stroke="#C98A0E" stroke-opacity=".6" stroke-width="3"/><path d="M${-rx * 0.7} ${-ry * 0.2}Q${-rx * 0.5} ${-ry * 0.66} ${-rx * 0.05} ${-ry * 0.62}" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".75"/><ellipse cx="${rx * 0.45}" cy="${ry * 0.3}" rx="${rx * 0.14}" ry="${ry * 0.13}" fill="#fff" opacity=".6"/></g>`;
  return p(190, 130, 130, 62, -8) + p(640, 330, 175, 70, 5) + p(840, 105, 90, 44, 12) + p(330, 385, 95, 36, -4);
};

export const SCENES = {
  home: {
    backdrop: () => {
      let s = `<defs>${blur("b6", 6)}${blur("b30", 26)}<linearGradient id="sun" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFF3BE" stop-opacity=".95"/><stop offset=".6" stop-color="#FFE9A0" stop-opacity=".12"/><stop offset="1" stop-color="#FFE9A0" stop-opacity="0"/></linearGradient></defs><rect y="-431" width="1600" height="1600" fill="#BFE3DA"/>`;
      for (let x = 0; x < 20; x++) for (let y = -5; y < 15; y++) if ((x + y) & 1) s += `<rect x="${x * 82 - 20}" y="${y * 82 - 30}" width="82" height="82" fill="#E9F5EC"/>`; 
      for (let x = 0; x < 20; x++) for (let y = -5; y < 15; y++) if (!((x + y) & 1)) s += `<g transform="translate(${x * 82 + 21} ${y * 82 + 11})" fill="#8FCABB"><circle r="6"/><circle cx="13" r="5"/><circle cx="-13" r="5"/><circle cy="13" r="5"/><circle cy="-13" r="5"/></g>`;
      s += `<path d="M-80 -60L520 -60L1180 800L380 800Z" fill="url(#sun)" filter="url(#b30)"/><path d="M700 -60L880 -60L1540 800L1300 800Z" fill="url(#sun)" opacity=".6" filter="url(#b30)"/>`;
      // A shelf above, and what waits to be cut below.
      s += plank(-180, "#C98B4C", "#8E5A2B") + at(300, -240, bowl("#F3E3B8", bits(9, 4, ["#F7A53B", "#7CB84A"])), 0, 0.9) + at(470, -226, garlic(), 0, 1.3) + at(560, -222, garlic(), -14, 1.1) + at(800, -250, pineapple(), 0, 0.95) + at(1010, -240, bowl("#C4641F", bits(9, 5, ["#E4412B", "#FFD9A0"]), "#D4552F"), 0, 0.9) + at(1210, -238, melon(), 0, 1);
      return s + at(330, 910, onion(), 74, 1.1) + at(620, 900, chili(), -12, 1.2) + at(720, 950, chili("#F2A51F", "#C97612"), 16, 1.1) + at(960, 910, lime(), 0, 1.1) + at(1070, 950, lime(), 50, 0.8) + at(1270, 920, herb(), 60, 1.1) + at(470, 1080, plate(), 0, 1.1) + at(820, 1080, garlic(), 8, 1.4) + at(1130, 1090, bowl("#D9912B", bits(10, 8, ["#E4412B", "#fff", "#6DAE3C"])), 0, 1);
    },
    board: () => board({ light: "#F7D79B", dark: "#E2AE68", edge: "#A9713A", grainColor: "#9A5F28", props: at(66, 470, lime(), 0) + at(98, 392, lime(), 40, 0.72) + at(70, 130, onion(), 8, 0.92) + at(1212, 140, bowl("#C4641F", bits(9, 5, ["#E4412B", "#FFD9A0", "#6DAE3C"])), 0) + at(1206, 420, chili(), -62) + at(1222, 510, chili("#F2A51F", "#C97612"), -28, 0.85) }),
  },
  river: {
    backdrop: () => {
      const r = rand(11);
      let s = `<defs>${blur("b6", 6)}${blur("b20", 18)}<linearGradient id="wa" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#58BFC4"/><stop offset="1" stop-color="#1F7F95"/></linearGradient>${grain("pg", 0.09, 0.004, "#4A2A16", 1.4, 8)}</defs><rect y="-431" width="1600" height="1600" fill="url(#wa)"/>`;
      for (let i = 0; i < 130; i++) { const x = r() * 1600, y = -431 + r() * 1600, w = 40 + r() * 80; s += line(`M${x} ${y}q${w / 4} -10 ${w / 2} 0t${w / 2} 0`, 4, "#C9F1EC", `opacity="${0.25 + r() * 0.35}"`); }
      s += `<g>${at(60, 120, lotusLeaf(), 20)}${at(150, 660, lotusLeaf(), 200, 0.8)}${at(1530, 90, lotusLeaf(), 120, 0.9)}${at(1500, 650, lotusLeaf(), 300)}${at(1490, 630, lotus(), 10, 0.9)}${at(80, -230, lotusLeaf(), 70, 1.1)}${at(1520, -300, lotusLeaf(), 10)}${at(1500, -290, lotus(), -8)}${at(90, 960, lotusLeaf(), 150, 1.1)}${at(110, 940, lotus(), 6)}${at(1530, 1010, lotusLeaf(), 260)}</g>`;
      // The boat.
      s += `<path d="M210 -480Q150 369 210 1218H1390Q1450 369 1390 -480Z" fill="#0b3b48" opacity=".45" filter="url(#b20)"/><path d="M230 -480Q170 369 230 1218H1370Q1430 369 1370 -480Z" fill="#8A5430" stroke="${INK}" stroke-width="7"/><path d="M262 -480Q206 369 262 1218H1338Q1394 369 1338 -480Z" fill="#B57945" stroke="${INK}" stroke-width="5"/><path d="M262 -480Q206 369 262 1218H1338Q1394 369 1338 -480Z" fill="#000" filter="url(#pg)"/>`;
      for (let x = 330; x < 1330; x += 104) s += line(`M${x} -440V1180`, 4, "#6B3E20", 'opacity=".7"');
      // The load of the boat.
      s += at(420, -190, pineapple(), -10, 1.1) + at(540, -170, pineapple(), 14, 1) + at(760, -180, melon(), -6, 1.2) + at(930, -200, melon(), 10, 1) + at(1170, -190, hat(), 0, 1.2) + at(660, -340, herb(), 80, 1.2) + at(980, -350, onion(), 84, 1.1);
      return s + at(400, 930, hat(), 0, 1.1) + at(640, 930, melon(), 12, 1.1) + at(830, 940, chili(), 10, 1.1) + at(960, 930, lime(), 0, 1) + at(1150, 930, pineapple(), -70, 1.1) + at(520, 1080, onion(), 80, 1.1) + at(900, 1080, herb(), 96, 1.2) + at(1200, 1090, garlic(), 0, 1.3);
    },
    board: () => board({ light: "#EFC78A", dark: "#CF9450", edge: "#8A5426", grainColor: "#7A431B", r: 60, props: at(70, 150, pineapple(), -12, 1) + at(76, 440, melon(), -14, 0.98) + at(1204, 440, hat(), 0, 0.98) + at(1214, 150, herb(), 14, 1.05) + at(1160, 236, chili(), 40, 0.62) }),
  },
  stall: {
    backdrop: () => {
      let s = `<defs>${blur("b6", 6)}${blur("b40", 40)}<radialGradient id="ember"><stop offset="0" stop-color="#FFC64A"/><stop offset=".55" stop-color="#F0561F"/><stop offset="1" stop-color="#5A1A18"/></radialGradient><linearGradient id="n" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#221A45"/><stop offset="1" stop-color="#40285A"/></linearGradient></defs><rect y="-431" width="1600" height="1600" fill="url(#n)"/>`;
      // The street behind the stall.
      const far = rand(5);
      for (let i = 0; i < 40; i++) s += `<circle cx="${far() * 1600}" cy="${-330 + far() * 330}" r="${8 + far() * 26}" fill="${["#FFB347", "#F0567A", "#7FD0E8", "#FFE27A"][i % 4]}" opacity="${0.12 + far() * 0.22}"/>`;
      for (let i = 0; i < 20; i++) s += `<path d="M${i * 80} -431H${i * 80 + 80}V-330A40 34 0 0 1 ${i * 80} -330Z" fill="${i % 2 ? "#FFF3D9" : "#E4412B"}" stroke="${INK}" stroke-width="4"/>`;
      for (const [x, k] of [[330, 1], [620, 0.8], [980, 0.8], [1270, 1]]) s += line(`M${x} -330V${-250 * k}`, 4, INK) + at(x, -200 * k, lantern(), 0, k);
      // A dented steel table under warm light.
      s += `<rect x="-20" y="92" width="1640" height="1100" fill="#3B3A66"/><rect x="-20" y="92" width="1640" height="16" fill="#7C7CB0"/>`;
      const r = rand(21);
      for (let i = 0; i < 80; i++) { const x = r() * 1600, y = 130 + r() * 1020; s += line(`M${x} ${y}h${50 + r() * 160}`, 2.5, "#7C80A3", `opacity="${0.2 + r() * 0.35}"`); }
      for (const [x, c] of [[180, "#FFB347"], [800, "#FF9A3C"], [1430, "#FFB347"]]) s += `<ellipse cx="${x}" cy="240" rx="330" ry="250" fill="${c}" opacity=".34" filter="url(#b40)" style="mix-blend-mode:screen"/>`;
      return s + at(380, 930, skewer("#E4573A"), 8, 1.2) + at(400, 990, skewer("#7DB34A"), 4, 1.2) + at(690, 950, grill(), 0, 1.2) + at(930, 930, beer(), 0, 1.2) + at(1030, 1000, beer(), 0, 1.1) + at(1240, 950, bowl("#D9912B", bits(10, 8, ["#E4412B", "#fff", "#6DAE3C"]), "#D4552F"), 0, 1.1) + at(560, 1110, lime(), 0, 1) + at(1140, 1110, chili(), 12, 1.2);
    },
    board: () => board({ light: "#E6B77C", dark: "#B87A44", edge: "#6E4024", grainColor: "#5E2F16", props: at(70, 430, grill(), 0, 1) + at(66, 180, skewer("#E4573A"), 74, 0.9) + at(110, 186, skewer("#7DB34A"), 80, 0.8) + at(1214, 140, beer(), 0, 1.1) + at(1212, 300, bowl("#D9912B", bits(10, 8, ["#E4412B", "#fff", "#6DAE3C"]), "#D4552F"), 0, 0.92) + at(1210, 460, lime(), 0, 0.9) }),
  },
  tet: {
    backdrop: () => {
      let s = `<defs>${blur("b6", 6)}${blur("b40", 40)}<radialGradient id="r"><stop offset="0" stop-color="#E5402F"/><stop offset="1" stop-color="#A81B22"/></radialGradient>${grain("tg", 0.003, 0.07, "#4A1B12", 1.6, 6)}</defs><rect y="-431" width="1600" height="1600" fill="#7E3420"/><rect y="-431" width="1600" height="1600" fill="#000" filter="url(#tg)"/><rect width="1600" height="738" fill="url(#r)"/><rect y="-8" width="1600" height="8" fill="#4A1B12" opacity=".5"/><rect y="738" width="1600" height="14" fill="#4A1B12" opacity=".5"/>`;
      for (let x = 0; x < 15; x++) for (let y = 0; y < 8; y++) { const X = x * 118 + (y % 2) * 59 - 20, Y = y * 104; s += `<g transform="translate(${X} ${Y})" fill="none" stroke="#F6B93B" stroke-width="3.5" opacity=".42"><circle r="30"/><path d="M0 -30Q14 -12 0 0Q-14 -12 0 -30M0 30Q14 12 0 0Q-14 12 0 30M-30 0Q-12 14 0 0Q-12 -14 -30 0M30 0Q12 14 0 0Q12 -14 30 0"/></g>`; }
      s += `<rect x="0" y="0" width="1600" height="20" fill="#F6B93B"/><rect x="0" y="718" width="1600" height="20" fill="#F6B93B"/>`;
      return s + `<ellipse cx="800" cy="330" rx="640" ry="260" fill="#FFD27A" opacity=".28" filter="url(#b40)"/>`
        + at(400, -170, chung(), 8, 1.1) + at(540, -140, chung(), -12, 0.9) + at(830, -190, branch(), 0, 1.1) + at(1150, -170, envelope(), 14, 1.1) + at(1250, -160, envelope(), -8, 1.1)
        + at(370, 940, envelope(), -16, 1.1) + at(470, 960, envelope(), 10, 1) + at(720, 950, bowl("#F3E3B8", bits(8, 12, ["#F7A53B", "#E4573A", "#7CB84A"]), "#D9342B"), 0, 1.2) + at(960, 950, chung(), 14, 1.1) + at(1200, 950, garlic(), 0, 1.4) + [420, 610, 860, 1080, 1290].map((x, i) => at(x, i % 2 ? 1070 : 1100, flower(), i * 30, 1.6)).join("");
    },
    board: () => board({ light: "#F2C48C", dark: "#D48B56", edge: "#8E4527", grainColor: "#8E3F1E", r: 44, props: at(84, 122, branch(), -8, 0.8) + at(72, 450, chung(), -8, 0.98) + at(1206, 130, envelope(), 12, 0.98) + at(1232, 168, envelope(), -10, 0.8) + at(1212, 330, bowl("#F3E3B8", bits(8, 12, ["#F7A53B", "#E4573A", "#7CB84A"]), "#D9342B"), 0, 0.95) + at(1206, 478, garlic(), 10, 1.15) }),
  },
  restaurant: {
    backdrop: () => {
      let s = `<defs>${blur("b6", 6)}${blur("b40", 44)}<linearGradient id="st" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5E7686"/><stop offset=".5" stop-color="#8DA5B2"/><stop offset="1" stop-color="#4E6473"/></linearGradient>${grain("sg", 0.002, 0.35, "#FFFFFF", 0.7, 4)}</defs><rect y="-431" width="1600" height="1600" fill="url(#st)"/><rect y="-431" width="1600" height="1600" fill="#000" filter="url(#sg)"/>`;
      s += `<rect y="-431" width="1600" height="491" fill="#24343F"/>`;
      for (let x = 0; x < 20; x++) for (let y = 0; y < 5; y++) s += `<rect x="${x * 82 + (y % 2) * 41 - 40}" y="${-428 + y * 84}" width="76" height="78" rx="6" fill="#2E4350"/>`;
      s += plank(-150, "#D7A93E", "#8E6A1E") + [330, 480, 630].map((x) => at(x, -215, plate(), 0, 0.95)).join("") + at(840, -215, bowl("#E2572B", bits(11, 14, ["#FFD75E", "#fff", "#6DAE3C"]), "#24343F"), 0, 0.95) + at(1080, -230, pan(), 180, 0.9) + at(1290, -215, plate(), 0, 0.95);
      s += `<rect y="56" width="1600" height="12" fill="#D7A93E"/>`;
      for (const x of [300, 372, 1190, 1262, 1334]) s += at(x, 60, ticket(), (x % 7) - 3, 0.95);
      for (const x of [330, 1270]) s += `<ellipse cx="${x}" cy="380" rx="360" ry="330" fill="#FFF1C9" opacity=".3" filter="url(#b40)"/>`;
      return s + at(400, 960, pan(), 60, 1.2) + at(720, 940, plate() + mint(), 0, 1.2) + at(960, 960, plate() + at(0, 0, lime(), 0, 0.62), 0, 1.2) + at(1220, 940, chili(), 8, 1.3) + at(1200, 1030, chili("#F2A51F", "#C97612"), -10, 1.2) + at(640, 1110, garlic(), 0, 1.2);
    },
    board: () => board({ light: "#FFF7E6", dark: "#EADBBE", edge: "#A9977A", grainColor: "#C9B48C", strength: 0.9, planks: false, r: 30, props: at(76, 420, pan(), 82, 0.98) + at(72, 160, plate() + at(0, 0, lime(), 0, 0.62), 0, 1) + at(1210, 140, plate() + mint(), 0, 1) + at(1212, 330, bowl("#E2572B", bits(11, 14, ["#FFD75E", "#fff", "#6DAE3C"]), "#24343F"), 0, 0.98) + at(1208, 476, chili(), -40, 0.95) }),
  },
};
