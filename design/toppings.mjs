// What may lie on the board beside the fish, and what the fish wear or wave.
// Half sizes match ToppingKind in GameCore/Sources/GameCore/Topping.swift: a
// picture fills that ellipse, because the pieces are cut out of it.
import { INK } from "./fish.mjs";

const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const fill = (d, c, w = 4.5, x = "") => `<path d="${d}" fill="${c}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" ${x}/>`;
const round = (id, a, b, c) => `<radialGradient id="${id}" cx=".36" cy=".3" r=".85"><stop offset="0" stop-color="${a}"/><stop offset=".55" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></radialGradient>`;
const shine = (x, y, r, turn = -30) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${r * 0.45}" transform="rotate(${turn} ${x} ${y})" fill="#fff" opacity=".75"/>`;
const drop = (x, y) => `<ellipse cx="${x}" cy="${y}" rx="32" ry="8" fill="${INK}" opacity=".28"/>`;

const chillies = () => {
  const one = (turn, dy, a, b) => `<g transform="rotate(${turn}) translate(0 ${dy})"><path d="M-25 -6Q-10 -17 8 -9Q26 0 31 17Q12 14 -4 10Q-22 8 -25 -6Z" fill="${a}" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>${line("M-14 -7Q2 -11 14 0", 3.5, "#fff", 'opacity=".7"')}${fill("M-31 -10Q-22 -15 -19 -5Q-23 5 -29 0Z", b, 3.5)}${line("M-29 -7Q-36 -10 -35 -17", 5, "#4F7A2A")}</g>`;
  return one(26, 8, "#D92B1E", "#6FA83A") + one(-22, -6, "#F0452F", "#7FB944");
};

const leaves = () => {
  let s = "";
  const leaf = (turn, size, c) => `<g transform="rotate(${turn}) scale(${size})"><path d="M0 4Q-13 -8 0 -31Q13 -8 0 4Z" fill="${c}" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>${line("M0 0V-22", 2.4, "#2F6B2A")}</g>`;
  for (const [t, z, c] of [[100, 1.02, "#4C9A3B"], [-104, 1.02, "#4C9A3B"], [150, 0.86, "#3F8A33"], [-150, 0.86, "#3F8A33"], [62, 1, "#63B24A"], [-62, 1, "#63B24A"], [30, 0.95, "#79C65A"], [-30, 0.95, "#79C65A"], [0, 0.95, "#8FD66C"]]) s += leaf(t, z, c);
  return s + `<circle r="7" fill="#C9EBA4" stroke="${INK}" stroke-width="3"/>`;
};

const cube = (x, y, r, turn) => `<g transform="translate(${x} ${y}) rotate(${turn})"><rect x="${-r}" y="${-r}" width="${2 * r}" height="${2 * r}" rx="${r * 0.35}" fill="#BFEBFA" stroke="${INK}" stroke-width="4"/><rect x="${-r * 0.55}" y="${-r * 0.55}" width="${r * 1.2}" height="${r * 1.2}" rx="${r * 0.2}" fill="#E9FAFF" opacity=".9"/>${line(`M${-r * 0.5} ${r * 0.1}V${-r * 0.5}H${r * 0.1}`, 3.5, "#fff")}</g>`;

const corns = () => {
  let s = "", seed = 11;
  const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const spots = [];
  for (let i = 0; i < 400 && spots.length < 22; i++) {
    const a = rand() * 2 * Math.PI, q = Math.sqrt(rand());
    const p = [Math.cos(a) * q * 26, Math.sin(a) * q * 22];
    if (spots.every(([x, y]) => Math.hypot(x - p[0], y - p[1]) > 9)) spots.push(p);
  }
  for (const [x, y] of spots.sort((a, b) => a[1] - b[1])) s += `<circle cx="${x}" cy="${y}" r="7.4" fill="${rand() < 0.3 ? "#6E4A36" : "#3E2A22"}" stroke="${INK}" stroke-width="2.6"/><circle cx="${x - 2.4}" cy="${y - 2.8}" r="2" fill="#C9A98F"/>`;
  return `<ellipse rx="33" ry="28" fill="#5B3D2E" opacity=".35"/>` + s;
};

const bowl = () => `<defs>${round("rim", "#FFFFFF", "#EAF2F5", "#B9CBD3")}${round("soup", "#FFB65C", "#EF7F2E", "#B84A17")}</defs>
<ellipse rx="60" ry="44" fill="url(#rim)" stroke="${INK}" stroke-width="5"/>
${Array.from({ length: 16 }, (_, i) => { const a = (i * Math.PI) / 8; return `<circle cx="${Math.cos(a) * 52}" cy="${Math.sin(a) * 37}" r="3.4" fill="#2F6FB0"/>`; }).join("")}
<ellipse cy="2" rx="43" ry="30" fill="url(#soup)" stroke="${INK}" stroke-width="4"/>
<circle cx="-14" cy="-4" r="6" fill="#FFD79A" opacity=".8"/><circle cx="12" cy="8" r="8" fill="#FFD79A" opacity=".7"/><circle cx="20" cy="-8" r="4" fill="#FFD79A" opacity=".8"/>
${line("M-26 8q8 -9 14 0t14 0", 5, "#5FA143")}${shine(-26, -24, 14, -34)}`;

const chopsticks = () => [[-5, -4], [7, 5]].map(([y, t]) => `<g transform="translate(0 ${y}) rotate(${t})"><path d="M-83 -4.5L83 -6.5V6.5L-83 4.5Q-86 0 -83 -4.5Z" fill="#B5502E" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/><path d="M40 -6L83 -6.5V6.5L40 6Z" fill="#2E1D18"/>${[46, 56, 66].map((x) => `<path d="M${x} -6V6" stroke="#F2C14E" stroke-width="3"/>`).join("")}${line("M-74 -1.5H30", 2.4, "#F2A37E", 'opacity=".8"')}</g>`).join("");

/** The jar to leave alone: striped tape and a warning sign. */
const sauce = () => `<defs><linearGradient id="j"><stop offset="0" stop-color="#8E3B1C"/><stop offset=".3" stop-color="#C7652E"/><stop offset="1" stop-color="#5E220F"/></linearGradient></defs>
${fill("M-26 -18Q-28 -26 -16 -28H16Q28 -26 26 -18V30Q26 42 14 42H-14Q-26 42 -26 30Z", "url(#j)", 5)}
${fill("M-19 -41H19V-27H-19Z", "#E4412B", 4.5)}${line("M-10 -40V-28M0 -40V-28M10 -40V-28", 2.6, "#8B171B")}
<path d="M0 -17L20 19H-20Z" fill="#FFD83D" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>${line("M0 -4V6", 6)}<circle cy="13" r="3.4" fill="${INK}"/>${line("M-20 -12V24", 4, "#fff", 'opacity=".5"')}`;

/** kind: [half width, half height, svg]. */
export const TOPPINGS = {
  tomato: [38, 36, `<defs>${round("g", "#FF8A66", "#EA3B28", "#B31E18")}</defs><path d="M0 -31Q20 -38 32 -20Q42 2 28 22Q14 36 0 34Q-14 36 -28 22Q-42 2 -32 -20Q-20 -38 0 -31Z" fill="url(#g)" stroke="${INK}" stroke-width="5"/>${shine(-16, -14, 9)}<path d="M0 -26Q-6 -14 -19 -14Q-9 -22 -16 -31Q-5 -27 0 -37Q5 -27 16 -31Q9 -22 19 -14Q6 -14 0 -26Z" fill="#5FA143" stroke="${INK}" stroke-width="3.6" stroke-linejoin="round"/>`],
  chilli: [34, 30, chillies()],
  lime: [34, 30, `<defs>${round("g", "#DDF27A", "#9CCB38", "#5E9423")}</defs><path d="M-33 0Q-28 -27 0 -28Q26 -27 30 -5Q37 -3 36 3Q31 7 27 10Q20 28 0 28Q-28 27 -33 0Z" fill="url(#g)" stroke="${INK}" stroke-width="5"/>${shine(-12, -13, 9)}${[[4, 4], [14, -8], [-8, 12], [12, 14], [-20, 4]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="1.9" fill="#5E9423"/>`).join("")}`],
  ice: [34, 30, cube(-13, 9, 14, -14) + cube(15, 9, 13, 12) + cube(1, -11, 15, 6)],
  onion: [34, 30, `<defs>${round("g", "#F4B8D6", "#B9588E", "#772C5B")}</defs><path d="M-2 -22Q6 -34 12 -31Q8 -24 12 -21Q33 -14 33 4Q30 28 0 28Q-32 28 -33 4Q-32 -14 -2 -22Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M-4 -18Q-24 2 -10 24M2 -18Q6 2 2 25M8 -18Q28 0 14 23", 2.6, "#7E3260", 'opacity=".75"')}${shine(-19, -3, 7, -60)}${line("M-7 28Q-9 32 -13 32M0 28V33M6 28Q8 32 12 32", 2.6, "#C9A27A")}`],
  sauce: [30, 44, sauce()],
  herbs: [34, 30, leaves()],
  pepper: [34, 30, corns()],
  bowl: [62, 46, bowl()],
  chopsticks: [85, 16, chopsticks()],
  golden: [26, 26, `<defs>${round("g", "#FFFBD0", "#FFD23C", "#C98A12")}</defs><path d="M-22 -9Q0 -31 22 -9Q26 18 0 25Q-26 18 -22 -9Z" fill="url(#g)" stroke="${INK}" stroke-width="4.5"/>${line("M-11 -5Q0 -15 11 -5M-13 5Q0 -5 13 5", 3, "#B57A0E")}${shine(-9, -11, 6)}`],
};

const splat = (r, seed) => {
  const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const n = 18;
  const p = Array.from({ length: n }, (_, i) => { const a = (i / n) * 2 * Math.PI, q = r * (i % 2 ? 0.62 + rand() * 0.14 : 0.8 + rand() * 0.2); return [Math.cos(a) * q, Math.sin(a) * q]; });
  let d = "";
  for (let i = 0; i < n; i++) { const a = p[i], b = p[(i + 1) % n], m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]; d += `${i ? "" : `M${m[0]} ${m[1]}`}Q${b[0]} ${b[1]} ${(b[0] + p[(i + 2) % n][0]) / 2} ${(b[1] + p[(i + 2) % n][1]) / 2}`; }
  return d + "Z";
};

/** name: [width, height, svg around 0,0]. */
export const EXTRAS = {
  /* Half closed: white, so the game can tint it like the skin. Eye radius 50. */
  lid: [112, 112, `<path d="M-50 6A50 50 0 0 1 50 6Q0 26 -50 6Z" fill="#fff" stroke="${INK}" stroke-width="8" stroke-linejoin="round"/>`],
  tongue: [48, 36, `<path d="M-20 -7Q4 -13 18 -2Q24 8 14 13Q0 14 -20 5Z" fill="#FF6F7D" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>${line("M-14 0Q2 -2 12 5", 2.6, "#C73A4C")}`],
  sweat: [32, 44, `<path d="M0 -17Q14 2 11 9Q6 18 0 18Q-6 18 -11 9Q-14 2 0 -17Z" fill="#8FDDF7" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>${line("M-4 6Q-3 11 1 12", 3, "#fff")}`],
  zed: [48, 48, `<path d="M-14 -16H14L-12 14H16" fill="none" stroke="${INK}" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/><path d="M-14 -16H14L-12 14H16" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>`],
  flag: [84, 104, `${line("M-26 46V-44", 9)}${line("M-26 44V-42", 3.6, "#D9A766")}<path d="M-24 -42Q-4 -52 12 -42T36 -40L34 -2Q14 -10 2 -4T-24 -4Z" fill="#fff" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>${line("M-12 -30Q4 -36 18 -30", 3, "#C9D6DE")}`],
  splat: [260, 260, `<defs><radialGradient id="s"><stop offset="0" stop-color="#E9F7A0" stop-opacity=".92"/><stop offset=".7" stop-color="#C5E05A" stop-opacity=".78"/><stop offset="1" stop-color="#A9CC3A" stop-opacity=".62"/></radialGradient></defs><path d="${splat(118, 7)}" fill="url(#s)"/><ellipse cx="-34" cy="-38" rx="26" ry="11" transform="rotate(-34 -34 -38)" fill="#fff" opacity=".6"/>`],
  spill: [480, 240, `<defs><radialGradient id="s"><stop offset="0" stop-color="#7A2F12" stop-opacity=".7"/><stop offset="1" stop-color="#8E3B1C" stop-opacity=".5"/></radialGradient></defs><g transform="scale(1.95 .95)"><path d="${splat(118, 31)}" fill="url(#s)"/></g><ellipse cx="-90" cy="-40" rx="60" ry="11" transform="rotate(-10 -90 -40)" fill="#fff" opacity=".3"/>`],
  /* A soft frame for tears, heat and cold; the game stretches and tints it. */
  edge: [256, 256, `<defs><radialGradient id="s" r=".72"><stop offset=".62" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#fff" stop-opacity=".95"/></radialGradient></defs><rect x="-128" y="-128" width="256" height="256" fill="url(#s)"/>`],
  /* From the bubble to who speaks, pointing down. */
  tip: [44, 40, `<path d="M-14 -20Q-8 6 0 17Q8 6 14 -20Z" fill="#fff"/>${line("M-14 -18Q-8 6 0 17Q8 6 14 -18", 4.5)}`],
};

/** On the board, under the topping. */
export const topping = (kind) => {
  const [w, h, svg] = TOPPINGS[kind];
  const flat = kind === "chopsticks" || kind === "bowl" ? "" : drop(3, h - 3);
  return { width: 2 * (w + 12), height: 2 * (h + 12), svg: flat + svg };
};
