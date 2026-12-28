// What may lie on the board beside the fish, and what the fish wear or wave.
// Half sizes match ToppingKind in GameCore/Sources/GameCore/Topping.swift: a
// picture fills that ellipse, because the pieces are cut out of it.
import { INK } from "./fish.mjs";

const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const fill = (d, c, w = 4.5, x = "") => `<path d="${d}" fill="${c}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" ${x}/>`;
const round = (id, a, b, c) => `<radialGradient id="${id}" cx=".36" cy=".3" r=".85"><stop offset="0" stop-color="${a}"/><stop offset=".55" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></radialGradient>`;
const shine = (x, y, r, turn = -30) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="${r * 0.45}" transform="rotate(${turn} ${x} ${y})" fill="#fff" opacity=".75"/>`;
const drop = (x, y, r = 32) => `<ellipse cx="${x}" cy="${y}" rx="${r}" ry="8" fill="${INK}" opacity=".28"/>`;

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

const down = (id, ...c) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${c.map((v, i) => `<stop offset="${i / (c.length - 1)}" stop-color="${v}"/>`).join("")}</linearGradient>`;
const dots = (list, r, c) => list.map(([x, y, q = 1]) => `<circle cx="${x}" cy="${y}" r="${r * q}" fill="${c}"/>`).join("");
const warning = (x, y, s) => `<g transform="translate(${x} ${y}) scale(${s})"><path d="M0 -17L20 19H-20Z" fill="#FFD83D" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>${line("M0 -4V6", 6)}<circle cy="13" r="3.4" fill="${INK}"/></g>`;

const cucumber = () => `<defs>${down("g", "#93D35F", "#4BA543", "#1E6A2D")}<clipPath id="c"><path d="M-71 1Q-72 -12 -54 -16Q-4 -20 46 -16.5Q71 -13 71.5 1Q71 13 48 16.5Q-4 20 -54 16Q-70 12 -71 1Z"/></clipPath></defs>
<path d="M-71 1Q-72 -12 -54 -16Q-4 -20 46 -16.5Q71 -13 71.5 1Q71 13 48 16.5Q-4 20 -54 16Q-70 12 -71 1Z" fill="url(#g)" stroke="${INK}" stroke-width="5"/>
<g clip-path="url(#c)">${line("M-56 -1Q-20 -4 8 -3M20 -3Q46 -3 66 0M-54 8Q-34 10 -20 10M-8 10Q30 11 62 6", 3.4, "#C9EE96", 'opacity=".9"')}${line("M-58 -8Q-46 -10 -38 -10M34 -10Q50 -10 60 -6", 3, "#C9EE96", 'opacity=".9"')}<ellipse cx="70" cy="1" rx="9" ry="12" fill="#D9F2A6" opacity=".75"/></g>
${dots([[-42, 3], [-26, -8], [2, 4], [18, 4], [40, 3], [12, -9], [52, 2]], 2, "#1E6A2D")}${line("M-26 -12Q0 -14 22 -12.5", 3.6, "#fff", 'opacity=".8"')}
<path d="M-73 -5Q-64 -9 -61 0Q-64 9 -73 6Q-70 0 -73 -5Z" fill="#B9D873" stroke="${INK}" stroke-width="3"/>`;

const carrot = () => `<defs>${down("g", "#FFB04F", "#F47B20", "#C4500F")}</defs>
${line("M-44 -5Q-54 -14 -62 -9M-44 0H-63M-44 5Q-54 14 -61 10", 9.5)}${line("M-44 -5Q-54 -14 -62 -9", 4.6, "#8FD15E")}${line("M-44 5Q-54 14 -61 10", 4.6, "#4C9A3B")}${line("M-44 0H-63", 4.6, "#6DB84A")}
<path d="M-45 -14Q-52 0 -45 14Q-34 20 -10 18Q32 15 56 6Q63 3 63 0Q62 -4 54 -7Q30 -16 -10 -18Q-34 -20 -45 -14Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
${line("M-30 -4Q-27 4 -30 11M-14 -15Q-11 -10 -12 -5M2 4Q4 9 2 14M18 -12Q21 -7 19 -2M34 2Q36 6 34 9M46 -7Q48 -4 47 -1", 2.8, "#A63F0A", 'opacity=".75"')}${line("M-37 -11Q-28 -14 -18 -13M-5 -12.5Q3 -12 10 -11", 3.8, "#fff", 'opacity=".75"')}`;

const lotus = () => `<defs>${down("g", "#FFF9EC", "#F3DDB8", "#C49A66")}</defs>
<path d="M42 -22Q8 -30 -22 -23Q-34 -19 -39 -8Q-46 -15 -54 -11Q-58 -7 -58 0Q-58 8 -54 11Q-46 15 -39 8Q-34 20 -22 23Q8 30 42 22Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
${line("M-39 -8Q-35 0 -39 8", 5, "#7A4A2A")}${line("M-37 -10L-41 -18M-37 10L-42 18M-40 12L-47 19", 3, "#7A4A2A")}${line("M-20 3Q-14 4 -9 3M-2 14Q6 16 13 14M6 -7Q11 -6 15 -7", 2.4, "#B58A58", 'opacity=".8"')}${line("M-22 -15Q-6 -20 14 -18.5", 4, "#fff", 'opacity=".9"')}
<ellipse cx="41" rx="17" ry="23" fill="#FFFAEE" stroke="${INK}" stroke-width="4.5"/>
${[[0, 0], ...Array.from({ length: 7 }, (_, i) => [Math.cos((i * 2 * Math.PI) / 7 - 1.57) * 9.6, Math.sin((i * 2 * Math.PI) / 7 - 1.57) * 13.6])].map(([x, y], i) => `<ellipse cx="${41 + x}" cy="${y}" rx="${i ? 3.3 : 2.4}" ry="${i ? 4.8 : 3.4}" fill="#7A4A2A"/>`).join("")}`;

const okra = () => `<defs>${down("g", "#B4E07A", "#6DB547", "#3B7F2E")}</defs>
<path d="M-28 -12Q8 -17 32 -8Q42 -4 46 3Q38 6 30 9Q4 17 -28 12Z" fill="url(#g)" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>
${line("M-26 -4Q12 -8 42 2M-26 5Q8 7 38 4", 2.8, "#2F6B2A")}${line("M-20 0Q8 -2 30 1", 2.4, "#D6F2A4")}${line("M-18 -8.5Q0 -11 16 -8.5", 3.2, "#fff", 'opacity=".8"')}
<path d="M-46 -4L-38 -5Q-34 -14 -26 -13Q-21 -6 -26 -2Q-21 5 -26 13Q-34 14 -38 5L-46 5Q-48 0 -46 -4Z" fill="#8CC653" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>${line("M-38 -1Q-33 -2 -30 -6", 2.4, "#D6F2A4")}`;

/** Bạc hà: the stem of the elephant ear, all sponge inside. */
const taro = () => `<defs>${down("g", "#E4F6BE", "#B5DC86", "#79AE52")}</defs>
<path d="M62 -14Q0 -17 -58 -15Q-75 -11 -75.5 0Q-75 12 -58 15Q0 17 62 14Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
${line("M-66 7Q-10 10 46 8M-68 -2Q-62 -2 -54 -2", 2.8, "#5E9440", 'opacity=".8"')}
<path d="M-50 -1Q-30 -8 -6 -6Q14 -5 32 -1Q12 5 -10 5Q-32 5 -50 -1Z" fill="#FBFFEC" stroke="#5E9440" stroke-width="2.4"/>${dots([[-36, -1], [-28, 1.5], [-25, -3], [-17, 0], [-9, -2.5], [-6, 2], [1, -1], [9, 1.5], [11, -2.5], [19, -0.5]], 1.7, "#A5CB7C")}
${line("M-60 -10Q-20 -12 20 -11", 3.4, "#fff", 'opacity=".85"')}
<ellipse cx="62" rx="13.5" ry="14" fill="#FBFFEC" stroke="${INK}" stroke-width="4.5"/>${dots([[62, 0, 1.2], [57, -4], [67, -4], [62, -8], [56, 3], [68, 3], [61, 7.5], [66, 8, 0.7], [53.5, -0.5, 0.7], [70.5, -0.5, 0.7]], 1.9, "#8DB866")}`;

const tofu = () => `<path d="M-41 -9Q-22 -20 -2 -31Q20 -23 41 -11V10Q22 22 2 32Q-20 24 -41 12Z" fill="#FFFBEE" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
<path d="M-39 -8L2 10V29.5Q-19 22 -39 11Z" fill="#FCF4E0"/><path d="M39 -9.5L2 10V29.5Q21 20 39 9Z" fill="#EADBBB"/>
${line("M-37 -8L2 10L37 -9M2 10V28", 4.2, "#EFB55A")}${line("M-37 -10Q-20 -19 -2 -28.5Q18 -21 37 -11", 3, "#F7D08A")}${line("M-36 11Q-18 20 2 28.5Q20 20 36 9", 3, "#D98E2B")}
${dots([[-28, 3], [-14, 15], [-24, 11, 0.7], [-10, 8, 0.7], [14, 14], [27, 4], [22, 12, 0.7]], 1.6, "#D9BE8C")}${shine(-11, -16, 10, -26)}`;

const lemongrass = () => `<defs><linearGradient id="g"><stop offset="0" stop-color="#FFFDF4"/><stop offset=".07" stop-color="#F3CFE2"/><stop offset=".2" stop-color="#DE9CC6"/><stop offset=".36" stop-color="#FBF3DC"/><stop offset=".55" stop-color="#CFE58B"/><stop offset="1" stop-color="#5FA83C"/></linearGradient></defs>
<path d="M-83 -5Q-78 -11 -62 -11.5Q-42 -11 -22 -8Q30 -6.5 80 -9.5L73 -4L84 -1L72 2.5L80 8.5Q30 7 -22 8Q-42 11 -62 11.5Q-78 11 -83 5Q-85 0 -83 -5Z" fill="url(#g)" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>
${line("M-66 -9Q-54 1 -20 2Q20 2 72 -4M-36 -8Q-14 -4 20 -3M-54 8Q-20 4 10 4Q44 4 68 3", 2.5, "#7E9C45", 'opacity=".85"')}${line("M-75 -7Q-71 0 -75 7", 2.6, "#A8578A")}${line("M-56 -7Q-44 -7 -34 -5.5M-22 -4.5Q0 -4 20 -4", 2.6, "#fff", 'opacity=".9"')}`;

const garlic = () => `<defs>${round("g", "#FFFFFF", "#F6EADF", "#CDB3BE")}</defs>
<path d="M-6 -27Q0 -30 7 -27Q5 -18 13 -14Q28 -7 28 8Q27 24 12 26Q6 29 0 26Q-6 29 -12 26Q-27 24 -28 8Q-28 -7 -13 -14Q-5 -18 -6 -27Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
${line("M-3 -18Q-17 0 -11 23M4 -18Q18 0 11 23", 3, "#8E6A78")}${line("M0 -14Q-3 4 0 21M-13 -8Q-22 2 -20 14M14 -8Q22 2 20 14", 2.2, "#C48FB0", 'opacity=".9"')}${shine(-19, -2, 6, -58)}${line("M-3 -25V-20M3 -25V-20", 2, "#C9A27A")}${line("M-5 26V28M0 26V29M5 26V28", 2.4, "#A97B4E")}`;

/** Two cloves in one copper skin, with a dry golden tip. */
const shallot = () => `<defs>${round("g", "#F58D8A", "#B62C4C", "#651233")}</defs>
<path d="M5 -12Q24 -6 24 9Q22 23 8 23Q-2 22 -3 8Q-2 -6 5 -12Z" fill="url(#g)" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>
<path d="M-1 -20Q4 -8 8 1Q12 22 -6 24Q-24 23 -23.5 5Q-21 -7 -8 -13Q-4 -16 -1 -20Z" fill="url(#g)" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>
<path d="M-9 -12Q-4 -17 -3 -25Q3 -22 9 -25Q7 -17 12 -9Q2 -5 -9 -12Z" fill="#E5AE62" stroke="${INK}" stroke-width="3.6" stroke-linejoin="round"/>${line("M2 -20Q1 -14 3 -11", 2, "#9A6226")}
${line("M-5 -7Q-15 4 -11 19M0 -6Q4 8 -1 19M13 -4Q19 6 14 18", 2.2, "#5C0F2E", 'opacity=".65"')}${shine(-16, 1, 5.5, -62)}`;

/** Another one to leave alone, with the sign of the sauce jar. */
const egg = () => `<defs>${round("g", "#FFE3C2", "#E2A26A", "#A9683B")}</defs><path d="M-30 1Q-29 -21 -3 -23Q29 -22 30 1Q29 21 -3 23Q-29 22 -30 1Z" fill="url(#g)" stroke="${INK}" stroke-width="5"/>
${dots([[-22, 6], [-17, 13, 0.7], [21, -9], [24, 2, 0.7], [18, 14], [-9, 18, 0.7], [13, -16, 0.7]], 1.8, "#9A5A30")}${warning(1, 1, 0.8)}${shine(-18, -11, 7, -34)}`;

const mushroom = () => `<defs>${round("g", "#FFFDF6", "#EFD6AE", "#B58A58")}${down("s", "#E3CDA9", "#FFF8E9", "#EAD6B4")}</defs>
<path d="M-15 6Q-12 16 -17 24Q-16 30 0 30Q17 30 17 24Q12 16 15 6Z" fill="url(#s)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
<path d="M-33.5 3Q-34 -28 0 -29.5Q34 -28 33.5 3Q32 13 20 13Q0 9 -20 13Q-32 13 -33.5 3Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>
<path d="M-25 8Q0 0 25 8Q14 12 0 10Q-14 12 -25 8Z" fill="#8C6A47"/>${line("M-14 8L-12 6M-5 8V5M5 8V5M14 8L12 6", 2, "#D9BE97")}
${dots([[9, -17], [19, -7, 0.8], [2, -9, 0.6], [-8, -4, 0.7]], 3.2, "#C99F6B")}${shine(-15, -16, 9)}${line("M-7 16Q-6 20 -8 24", 3, "#fff")}`;

/** Awake, and about to jump. */
const shrimp = () => `<defs><linearGradient id="g" x1="0" y1=".1" x2=".9" y2=".9"><stop offset="0" stop-color="#DCEBF1"/><stop offset=".4" stop-color="#B4CDD9"/><stop offset=".7" stop-color="#F3BDB3"/><stop offset="1" stop-color="#F08C80"/></linearGradient></defs>
${line("M-29 -15Q-34 -31 -18 -33M-24 -17Q-22 -31 -4 -32", 2.8)}${line("M-20 6L-24 14M-12 6L-15 14M-4 4L-5 11M4 2L5 8", 3.6, "#D9685F")}
<path d="M12 14Q0 3 -15 8Q-19 13 -11 16Q-20 19 -16 25Q0 29 13 22Z" fill="#FF8A70" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/>${line("M6 16Q-2 12 -9 12M6 20Q-2 22 -10 22", 2.2, "#C4483A")}
<path d="M-39 -11L-25 -17Q-12 -24 5 -23.5Q35 -21 35.5 2Q33 22 11 23Q7 18 11 13Q21 11 18 3Q12 -1 2 3Q-12 8 -24 7Q-34 5 -34 -6Z" fill="url(#g)" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>
${line("M-3 -22Q-9 -8 -4 4M10 -21.5Q5 -10 9 -1M23 -17Q15 -9 17 0M32 -7Q24 -5 20 3M33 8Q26 6 20 8M25 18Q22 14 17 12", 2.8, "#64879A")}${line("M1 -18.5Q4 -19 6 -18.5M14 -17Q17 -16 18 -15", 3, "#fff", 'opacity=".85"')}
<circle cx="-18" cy="-8" r="9" fill="#fff" stroke="${INK}" stroke-width="3.6"/><circle cx="-20" cy="-8" r="4.6" fill="#2A160E"/><circle cx="-18.5" cy="-10" r="1.7" fill="#fff"/>${line("M-30 1Q-26 5 -21 3", 2.6)}`;

/** Bún: a nest of white rice noodles. */
const noodles = () => {
  const strand = (cx, cy, rx, ry, turn, from, to) => {
    const at = (a) => `${(cx + Math.cos(a) * rx).toFixed(1)} ${(cy + Math.sin(a) * ry).toFixed(1)}`;
    return `<path transform="rotate(${turn})" d="M${at(from)}${Array.from({ length: 40 }, (_, i) => `L${at(from + ((to - from) * (i + 1)) / 40)}`).join("")}"/>`;
  };
  // Every strand has its own edge, so that the ones on top stay readable.
  const lay = (d) => `<g fill="none" stroke-linecap="round" stroke-linejoin="round"><g stroke="#A98C62" stroke-width="7.4">${d}</g><g stroke="#FFFDF4" stroke-width="4.4">${d}</g></g>`;
  const loops = [[0, 0, 47, 25, 0, 0, 6.28], [-9, 1, 34, 23, 0, 0, 6.28], [10, -1, 35, 23, 0, 0, 6.28], [0, 2, 40, 17, -12, 0, 6.28], [-14, 2, 25, 16, 10, 1, 7.28], [16, -1, 24, 16, -14, 4, 10.28], [1, -3, 27, 15, 0, 2.6, 8.4], [2, 3, 19, 11, -16, 0.4, 6], [-1, 0, 10, 5.5, 12, 2, 7.6]];
  return `<path d="M-53 2Q-54 -14 -38 -22Q-20 -32 4 -31Q36 -30 48 -14Q56 0 50 13Q38 30 6 31.5Q-28 32 -44 20Q-53 13 -53 2Z" fill="#C9AF84" stroke="${INK}" stroke-width="5"/>${loops.map((l) => lay(strand(...l))).join("")}`;
};

const pineapple = () => {
  let edge = "";
  const n = 15, at = (i, k) => [-15 + Math.cos((i / n) * 2 * Math.PI) * 46.5 * k, Math.sin((i / n) * 2 * Math.PI) * 39 * k].map((v) => v.toFixed(1)).join(" ");
  for (let i = 0; i < n; i++) edge += `${i ? "" : `M${at(0, 0.98)}`}Q${at(i + 0.5, 1.09)} ${at(i + 1, 0.98)}`;
  const leaf = (turn, size, c) => `<g transform="translate(22 0) rotate(${turn}) scale(${size})"><path d="M-4 -9Q24 -13 42 0Q24 11 -4 9Z" fill="${c}" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>${line("M6 -2Q20 -3 30 -1", 2.4, "#D6F2A4", 'opacity=".8"')}</g>`;
  let grid = "";
  for (let i = -6; i < 7; i++) grid += `M${-15 + i * 17 - 44} -44L${-15 + i * 17 + 44} 44M${-15 + i * 17 + 44} -44L${-15 + i * 17 - 44} 44`;
  const eyes = [];
  for (let r = -4; r <= 4; r++) for (let c = -5; c <= 5; c++) { const x = -15 + c * 17 + (r % 2 ? 8.5 : 0), y = r * 8.5; if (Math.hypot((x + 15) / 41, y / 34) < 1) eyes.push([x, y]); }
  return `<defs>${round("g", "#FFE772", "#F7AE2B", "#B9601A")}<clipPath id="c"><path d="${edge}Z"/></clipPath></defs>
${[[-62, 0.93, "#3F8A33"], [62, 0.93, "#3F8A33"], [-38, 1.02, "#4C9A3B"], [38, 1.02, "#4C9A3B"], [-17, 1.03, "#63B24A"], [17, 1.03, "#63B24A"], [0, 0.98, "#8FD66C"]].map((l) => leaf(...l)).join("")}
<path d="${edge}Z" fill="url(#g)" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/><g clip-path="url(#c)">${line(grid, 2.6, "#A5561A", 'opacity=".7"')}</g>
${eyes.map(([x, y]) => `<path d="M${x - 3} ${y + 2}L${x - 1} ${y - 4}L${x + 3} ${y + 2}Z" fill="#7A3D12"/>`).join("")}${shine(-38, -20, 10, -38)}`;
};

const coconut = () => `<defs>${round("g", "#C98F5A", "#8B5531", "#4A2815")}</defs><path d="M-49 2Q-48 -30 -22 -42Q0 -52 22 -42Q48 -30 49 2Q47 34 22 43Q0 51 -22 43Q-47 34 -49 2Z" fill="url(#g)" stroke="${INK}" stroke-width="5"/>
${line("M-40 -10Q-34 -26 -22 -34M-42 6Q-42 14 -38 20M-32 2Q-32 20 -20 32M-14 26Q-10 36 -2 41M8 28Q14 34 12 40M24 20Q30 26 24 34M36 -2Q40 10 34 20M26 -34Q38 -24 41 -12M-6 -44Q2 -46 10 -43", 2.8, "#3E2112", 'opacity=".6"')}${line("M-36 -2Q-34 -14 -28 -20M-24 10Q-22 20 -14 24M2 26Q4 34 6 36M20 12Q28 12 30 6M30 -20Q34 -14 34 -8M-26 26Q-24 30 -20 33", 2.6, "#E3B481", 'opacity=".65"')}
<circle cx="-12" cy="-14" r="8" fill="#2E170C"/><circle cx="13" cy="-15" r="8" fill="#2E170C"/><circle cx="1" cy="7" r="9" fill="#2E170C"/>${dots([[-14, -17], [11, -18], [-1.5, 4]], 2.3, "#A9744A")}${shine(-26, -28, 9, -42)}`;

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
  cucumber: [74, 20, cucumber()],
  carrot: [66, 20, carrot()],
  lotus: [60, 27, lotus()],
  okra: [48, 16, okra()],
  taro: [78, 18, taro()],
  tofu: [44, 34, tofu()],
  lemongrass: [86, 13, lemongrass()],
  garlic: [30, 30, garlic()],
  shallot: [26, 26, shallot()],
  egg: [32, 25, egg()],
  mushroom: [36, 32, mushroom()],
  shrimp: [38, 26, shrimp()],
  noodles: [56, 34, noodles()],
  pineapple: [64, 44, pineapple()],
  coconut: [52, 50, coconut()],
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
  /* A blade got stuck and left this cut; it lies over any food. */
  notch: [28, 90, `<path d="M0 -41Q11 -18 10 2Q9 24 0 41Q-10 22 -10 0Q-9 -20 0 -41Z" fill="#FFF3DF" stroke="${INK}" stroke-width="2.6" stroke-linejoin="round"/><path d="M1 -33Q6 -14 5 3Q4 20 0 33Q-5 16 -5 0Q-4 -16 1 -33Z" fill="#2A160E"/>${line("M-7 -12Q-8 2 -6 14", 1.8, "#fff")}${line("M7.6 -10Q8.4 4 7 16", 1.8, "#D9B98E")}`],
};

/** Half the width of the shadow, where 32 does not fit. 0: none. */
const SHADOW = { bowl: 0, chopsticks: 0, cucumber: 66, carrot: 52, lotus: 50, okra: 40, taro: 70, tofu: 38, lemongrass: 78, garlic: 28, shallot: 24, noodles: 50, pineapple: 52, coconut: 44 };

/** On the board, under the topping. */
export const topping = (kind) => {
  const [w, h, svg] = TOPPINGS[kind];
  const r = SHADOW[kind] ?? 32;
  return { width: 2 * (w + 12), height: 2 * (h + 12), svg: (r ? drop(3, h - 3, r) : "") + svg };
};
