// What the fish pull out of nowhere, what the cook takes along, and the badges
// of a team. All original, and nothing sharper than a kitchen has.
import { INK } from "./fish.mjs";

const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const shape = (d, fill, w = 5, x = "") => `<path d="${d}" fill="${fill}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" ${x}/>`;
const down = (id, ...stops) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${stops.map((c, i) => `<stop offset="${i / (stops.length - 1)}" stop-color="${c}"/>`).join("")}</linearGradient>`;

const PINK = "#FF7FA8", TEAL = "#2FA8A2", GOLD = "#FFD23C", RED = "#E4412B", CREAM = "#FFF3DF";

/** A paper parasol with a flower on it. The handle ends at the bottom. */
const umbrella = `<defs>${down("u", "#FF9EBB", "#F0527F")}</defs>
${line("M0 -70V74Q0 92 14 92Q27 92 26 78", 11)}${line("M0 -70V74Q0 92 14 92Q27 92 26 78", 5, "#E6B36C")}
${shape("M-112 6Q-104 -84 0 -92Q104 -84 112 6Q92 -10 74 6Q56 -12 37 6Q19 -12 0 6Q-19 -12 -37 6Q-56 -12 -74 6Q-92 -10 -112 6Z", "url(#u)")}
<path d="M-37 6Q-56 -12 -74 6Q-66 -64 0 -92Q-40 -60 -37 6ZM37 6Q56 -12 74 6Q66 -64 0 -92Q40 -60 37 6Z" fill="#FFE3EC" stroke="${INK}" stroke-width="3.5" stroke-linejoin="round"/>
<circle cy="-92" r="8" fill="${GOLD}" stroke="${INK}" stroke-width="4"/>${line("M-92 -22Q-80 -58 -48 -74", 5, "#fff", 'opacity=".8"')}`;

/** An aluminium lid with a wooden knob. It covers a whole fish. */
const lid = `<defs>${down("l", "#FFFFFF", "#C9D8E0", "#8FA5B1")}</defs>
${shape("M-122 46Q-118 -42 0 -48Q118 -42 122 46Z", "url(#l)")}${shape("M-132 42Q0 28 132 42Q136 60 120 64Q0 52 -120 64Q-136 60 -132 42Z", "#DCE8EE")}
${line("M-96 24Q-88 -18 -44 -30", 7, "#fff")}${line("M-60 26Q-52 0 -22 -10", 4, "#fff", 'opacity=".7"')}
<path d="M58 -20Q86 -8 96 22" fill="none" stroke="#6E8592" stroke-width="5" stroke-linecap="round" opacity=".7"/>
${shape("M-12 -46V-58H12V-46Z", "#8FA5B1", 4)}${shape("M-26 -60Q-26 -74 0 -74Q26 -74 26 -60Q14 -54 0 -54Q-14 -54 -26 -60Z", "#B4622D", 4.5)}`;

/** A bath toy with a valve and a painted smile. Nobody looks twice, or do they? */
const decoy = `<defs>${down("d", "#FFE98A", "#FFC02E", "#E88A12")}</defs>
${shape("M-66 0Q-108 -44 -120 -38Q-112 -14 -116 0Q-112 14 -120 38Q-108 44 -66 0Z", "#FF8A2B")}
${shape("M-82 0Q-60 -48 12 -50Q92 -48 112 -4Q96 44 12 48Q-58 46 -82 0Z", "url(#d)")}
${shape("M-18 -48Q8 -76 40 -47Z", "#FF8A2B")}${line("M-76 4Q10 20 108 -2", 3, "#B3650C", 'stroke-dasharray="9 8"')}
<circle cx="64" cy="-14" r="15" fill="#fff" stroke="${INK}" stroke-width="4.5"/><path d="M57 -21L71 -7M71 -21L57 -7" stroke="${INK}" stroke-width="5" stroke-linecap="round"/>
${line("M78 16Q90 18 98 8", 4.5)}<circle cx="44" cy="8" r="8" fill="#FF7B6B" opacity=".6"/>
${shape("M-20 14H4V32H-20Z", "#fff", 4)}${line("M-8 14V8M-14 8H-2", 5)}${line("M-52 -22Q-24 -38 14 -38", 6, "#fff", 'opacity=".85"')}`;

/** A sampan, seen from the side. The fish sits behind this wall. */
const boat = `<defs>${down("b", "#C98A48", "#8A5227")}</defs>
${shape("M-146 -34Q-100 -8 0 -8Q100 -8 146 -34Q138 34 88 40H-88Q-138 34 -146 -34Z", "url(#b)")}
${line("M-128 -4Q-60 12 0 12T128 -4", 4, "#5F3219")}${line("M-114 18Q-50 30 0 30T114 18", 3.5, "#5F3219", 'opacity=".7"')}
${shape("M-138 -34Q-100 -14 0 -14Q100 -14 138 -34Q140 -24 134 -18Q90 0 0 0Q-90 0 -134 -18Q-140 -24 -138 -34Z", "#F0C27B", 4)}
<circle cx="112" cy="4" r="10" fill="#fff" stroke="${INK}" stroke-width="4"/><circle cx="114" cy="4" r="4.5" fill="${INK}"/><circle cx="-112" cy="4" r="10" fill="#fff" stroke="${INK}" stroke-width="4"/><circle cx="-110" cy="4" r="4.5" fill="${INK}"/>`;

const oar = `${line("M-66 0H30", 11)}${line("M-66 0H30", 5, "#F0C27B")}${shape("M22 -13Q46 -18 66 -9Q72 0 66 9Q46 18 22 13Q30 0 22 -13Z", "#E6A856", 4.5)}${line("M38 0H56", 3, "#A9682A")}`;

/** An oven mitt for the left fin. The other one is its mirror picture. */
const mitt = `<defs>${down("m", "#FF8F7A", "#D9372A")}</defs>
${shape("M-22 44Q-34 0 -28 -26Q-22 -52 4 -50Q26 -46 25 -16Q36 -30 45 -18Q50 -8 34 10Q28 18 24 44Z", "url(#m)")}
${shape("M-27 40H29Q34 52 27 60H-25Q-33 52 -27 40Z", CREAM, 4.5)}
${line("M-14 -22Q-10 -38 4 -38", 5, "#fff", 'opacity=".75"')}<path d="M0 22C-14 10 -12 -2 -4 -2Q0 -2 0 4Q0 -2 5 -2C13 -2 14 10 0 22Z" fill="#fff" opacity=".9"/>`;

/** The cook's checked towel. It is held at the left. */
const towel = `<defs><clipPath id="t"><path d="M-70 -44Q-30 -62 6 -46T72 -50Q60 -10 70 40Q34 58 2 42T-66 48Q-58 4 -70 -44Z"/></clipPath></defs>
<g clip-path="url(#t)"><rect x="-90" y="-70" width="180" height="140" fill="#fff"/>${[-70, -34, 2, 38].map((x) => `<rect x="${x}" y="-70" width="18" height="140" fill="${RED}" opacity=".62"/>`).join("")}${[-52, -16, 20].map((y) => `<rect x="-90" y="${y}" width="180" height="18" fill="${RED}" opacity=".62"/>`).join("")}</g>
${line("M-70 -44Q-30 -62 6 -46T72 -50Q60 -10 70 40Q34 58 2 42T-66 48Q-58 4 -70 -44Z", 5)}`;

/** One turn of a rope, from handle to handle. */
const rope = `${line("M-150 0Q-140 -112 0 -114Q140 -112 150 0", 12)}<path d="M-150 0Q-140 -112 0 -114Q140 -112 150 0" fill="none" stroke="#F7D27A" stroke-width="6"/><path d="M-150 0Q-140 -112 0 -114Q140 -112 150 0" fill="none" stroke="#C98A2E" stroke-width="6" stroke-dasharray="5 13"/>
${[-150, 150].map((x) => `<rect x="${x - 9}" y="-6" width="18" height="44" rx="8" fill="${RED}" stroke="${INK}" stroke-width="4.5"/>`).join("")}`;

/** One moment please: a banana makes a fine telephone. */
const phone = `<defs>${down("p", "#FFF08A", "#F2B21E")}</defs>
${shape("M-50 -22Q-36 26 10 26Q44 24 54 -14Q56 -24 48 -26Q42 -26 40 -18Q28 4 4 2Q-24 0 -36 -28Q-42 -34 -48 -32Q-53 -30 -50 -22Z", "url(#p)")}
${line("M-40 -18Q-26 12 8 13Q32 12 44 -10", 3, "#C98212")}${shape("M-50 -22Q-54 -34 -47 -40L-38 -37L-36 -28Q-42 -34 -50 -22Z", "#6B4A1E", 4)}${line("M50 -20L52 -26", 6, "#6B4A1E")}
${line("M64 -30Q74 -20 72 -6M74 -40Q90 -24 86 -2", 4.5, "#fff")}`;

/** A yellow card, and the fin that holds it. */
const card = `<g transform="rotate(8)">${shape("M-26 -48H26Q31 -48 31 -43V25Q31 30 26 30H-26Q-31 30 -31 25V-43Q-31 -48 -26 -48Z", GOLD)}${line("M-20 -36V-6", 5, "#FFF6B8")}</g>
${line("M2 -32V-10", 9)}<circle cx="0" cy="6" r="6" fill="${INK}"/>`;

const whistle = `<defs>${down("w", "#7FE3DA", "#1F8F8D")}</defs>${line("M-6 -16Q-16 -34 -34 -30", 4, RED)}
${shape("M-14 -16H34V0H12Q10 20 -10 20Q-32 18 -32 0Q-30 -16 -14 -16Z", "url(#w)", 4.5)}<circle cx="-11" cy="1" r="8" fill="#0E4A4C"/>${line("M10 -10H28", 3.5, "#fff")}`;

/** "The end", painted on a bed sheet. The word is put on it by the game. */
const banner = `<defs>${down("n", "#FF6B55", "#C9261E")}</defs>
${line("M-292 -46V50M292 -46V50", 15)}${line("M-292 -44V48M292 -44V48", 7, "#E6B36C")}
${shape("M-284 -38Q-140 -24 0 -30T284 -38V34Q140 46 0 40T-284 34Z", "url(#n)")}
${line("M-270 -26Q-140 -13 0 -19T270 -26M-270 23Q-140 34 0 29T270 23", 4, GOLD)}
${[-250, 250].map((x) => `<g transform="translate(${x} 0) scale(.72)"><path d="M0 -24L7 -7L25 -7L11 5L16 22L0 12L-16 22L-11 5L-25 -7L-7 -7Z" fill="${GOLD}" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/></g>`).join("")}`;

/** The boss fights with the biggest ladle of the kitchen. The handle is at the left. */
const ladle = `<defs>${down("e", "#FFFFFF", "#C9D8E0", "#8297A3")}</defs>
${line("M-118 0Q-30 -14 60 -2", 20)}${line("M-118 0Q-30 -14 60 -2", 11, "#C9D8E0")}${line("M-60 -8Q0 -11 50 -4", 3.5, "#fff")}
${shape("M-124 -10H-62Q-56 0 -62 10H-124Q-134 0 -124 -10Z", "#B4622D", 5)}<circle cx="-114" r="4" fill="${CREAM}"/>
${shape("M48 -32Q86 -44 116 -26Q126 6 98 26Q66 36 50 12Q40 -12 48 -32Z", "url(#e)")}<ellipse cx="84" cy="-14" rx="28" ry="13" transform="rotate(6 84 -14)" fill="#7E95A2" stroke="${INK}" stroke-width="3.5"/>${line("M62 8Q74 20 92 17", 4, "#fff")}`;

/** A roll of cloth, ready to wipe. */
const roll = `<defs>${down("r", "#FFFFFF", "#DDE9EE")}</defs>
${shape("M-34 -30H30Q48 -26 48 0Q48 26 30 32H-34Q-50 24 -50 0Q-50 -24 -34 -30Z", "url(#r)")}
${line("M-14 -30V32M4 -30V32M20 -30V32", 7, RED, 'opacity=".7"')}<ellipse cx="-34" cy="1" rx="16" ry="31" fill="#fff" stroke="${INK}" stroke-width="5"/>${line("M-34 14Q-42 8 -41 -2Q-39 -15 -31 -12Q-25 -5 -30 4", 4, RED)}`;

/** A ball of rice bran on a leaf: no fish says no. */
const bait = `<defs>${down("a", "#FFD9A0", "#C9803A")}</defs>
${shape("M-52 14Q-40 -10 0 -8Q42 -10 54 10Q34 36 0 36Q-36 36 -52 14Z", "#6DB04B")}${line("M-42 14Q0 20 44 10", 3.5, "#3F7F2C")}
<circle cx="0" cy="-8" r="29" fill="url(#a)" stroke="${INK}" stroke-width="5"/>${[[-12, -4], [4, 6], [14, -12], [-2, -20], [-16, -18], [12, 4]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="3" fill="#8A4F1F"/>`).join("")}
${line("M-17 -22Q-10 -31 0 -31", 4.5, "#fff", 'opacity=".85"')}${line("M-26 -46Q-34 -54 -26 -62M0 -46Q-8 -54 0 -62M26 -46Q18 -54 26 -62", 4, "#fff", 'opacity=".9"')}`;

/** A shaker with a hat. */
const salt = `<defs>${down("s", "#FFFFFF", "#CFE3EC")}</defs>
${shape("M-28 -18H28L36 40Q36 50 26 50H-26Q-36 50 -36 40Z", "url(#s)")}${shape("M-30 -18Q-30 -48 0 -48Q30 -48 30 -18Z", TEAL)}
${[[-12, -31], [0, -37], [12, -31], [0, -26]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="3.6" fill="${INK}"/>`).join("")}${line("M-22 -4L-26 34", 5, "#fff")}
<path d="M-16 40Q-14 12 0 18Q12 10 18 40Z" fill="#fff" stroke="#9FC0CE" stroke-width="3"/>`;

let seed = 11;
const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
/** Grains on the board, as far as they work. */
const saltRing = `${Array.from({ length: 210 }, (_, i) => {
  const a = (i / 210) * 2 * Math.PI, r = 158 + (rand() - 0.5) * 20;
  return `<rect x="${(Math.cos(a) * r).toFixed(1)}" y="${(Math.sin(a) * r).toFixed(1)}" width="${(6 + rand() * 6).toFixed(1)}" height="${(6 + rand() * 6).toFixed(1)}" rx="2" transform="rotate(${Math.round(rand() * 90)} ${(Math.cos(a) * r).toFixed(1)} ${(Math.sin(a) * r).toFixed(1)})" fill="#fff" stroke="#7C97A3" stroke-width="1.6"/>`;
}).join("")}${Array.from({ length: 60 }, () => { const a = rand() * 6.3, r = rand() * 140; return `<circle cx="${(Math.cos(a) * r).toFixed(1)}" cy="${(Math.sin(a) * r).toFixed(1)}" r="${(1.6 + rand() * 2).toFixed(1)}" fill="#fff" opacity=".85"/>`; }).join("")}`;

const tongs = `<defs>${down("g", "#F2C98A", "#B8772F")}</defs>
${shape("M-46 40Q-52 32 -44 24L20 -40Q32 -48 40 -40Q30 -30 26 -20L-34 42Q-40 46 -46 40Z", "url(#g)")}${shape("M-20 50Q-26 44 -20 36L36 -14Q48 -20 52 -10Q42 -4 36 4L-10 50Q-16 54 -20 50Z", "url(#g)")}
<circle cx="-28" cy="34" r="12" fill="${RED}" stroke="${INK}" stroke-width="4.5"/>${line("M-6 2L16 -20", 4, "#fff", 'opacity=".7"')}`;

/** The lid on its edge, seen from above: a wall that no fish passes. */
const wall = `<defs><linearGradient id="k"><stop offset="0" stop-color="#8FA5B1"/><stop offset=".4" stop-color="#fff"/><stop offset="1" stop-color="#A9BCC7"/></linearGradient></defs>
<ellipse cx="8" cy="6" rx="38" ry="121" fill="${INK}" opacity=".28"/><ellipse rx="32" ry="118" fill="url(#k)" stroke="${INK}" stroke-width="5.5"/><ellipse cx="6" rx="20" ry="96" fill="none" stroke="#7E95A2" stroke-width="4"/>
${shape("M4 -16H24Q34 -14 34 0Q34 14 24 16H4Z", "#B4622D", 4.5)}${line("M-16 -72Q-22 -34 -22 0", 6, "#fff")}`;

const badge = (fill, inside) => `<circle cy="3" r="31" fill="${INK}"/><circle r="30" fill="${fill}" stroke="${INK}" stroke-width="5"/>${inside}`;
/** Looks through a spyglass. */
const lookout = badge("#8FD8F5", `${shape("M-20 8L6 -10L14 2L-13 20Z", "#B4622D", 4)}${shape("M4 -13L19 -22Q26 -14 27 -4L13 5Z", GOLD, 4)}${line("M-22 -14Q-16 -20 -9 -18", 4)}`);
/** Two eyes behind a wall. */
const coward = badge("#C9B6F2", `${[-10, 10].map((x) => `<circle cx="${x}" cy="-7" r="9" fill="#fff" stroke="${INK}" stroke-width="3.6"/><circle cx="${x}" cy="-3" r="4" fill="${INK}"/>`).join("")}${shape("M-25 4H25Q24 14 18 21H-18Q-24 14 -25 4Z", "#E08A4F", 4)}${line("M-8 5V20M9 5V20", 3)}`);
/** A fist of a fin. */
const bully = badge("#FF9A7A", `${shape("M-17 -8Q-18 -18 -8 -18Q-2 -22 4 -18Q12 -21 16 -13Q22 -4 18 6Q14 18 0 18Q-16 18 -18 4Z", CREAM, 4.5)}${line("M-7 -17V-6M4 -18V-6M-17 0Q-6 -4 2 2", 3.6)}`);
/** A leaf that mends everything. */
const healer = badge("#B8EBA0", `<path d="M0 18C-24 2 -20 -16 -8 -16Q-1 -16 0 -8Q1 -16 8 -16C20 -16 24 2 0 18Z" fill="#fff" stroke="${INK}" stroke-width="4.5" stroke-linejoin="round"/>${line("M0 -1V9M-5 4H5", 4.5, "#3F9F4A")}`);
/** The boss is ready for a way of hitting. */
const shield = `${shape("M0 -34Q14 -26 30 -26Q32 14 0 35Q-32 14 -30 -26Q-14 -26 0 -34Z", GOLD)}${line("M-20 -17Q-19 6 -6 20", 4.5, "#FFF6B8")}`;

/** name: [width, height, svg around 0,0]. */
export const PROPS = {
  "trick-umbrella": [240, 210, umbrella], "trick-lid": [280, 150, lid], "trick-decoy": [250, 150, decoy],
  "trick-boat": [304, 92, boat], oar: [150, 44, oar], "trick-clamp": [106, 124, mitt], "trick-thief": [156, 124, towel],
  "trick-rope": [330, 240, rope], "trick-phone": [186, 96, phone], "trick-whistle": [84, 104, card], whistle: [84, 64, whistle],
  "trick-banner": [612, 112, banner], "trick-duel": [264, 92, ladle],
  "tool-towel": [112, 80, roll], "tool-bait": [124, 136, bait], "tool-salt": [88, 112, salt], "tool-tongs": [116, 116, tongs],
  "salt-ring": [360, 360, saltRing], "lid-wall": [96, 256, wall],
  "role-lookout": [72, 76, lookout], "role-coward": [72, 76, coward], "role-bully": [72, 76, bully], "role-healer": [72, 76, healer],
  shield: [76, 84, shield],
};
