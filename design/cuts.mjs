// What a blade leaves on a board. Each board has its own wood, and each knife
// its own cut: slim, wide and deep, or fine.
import { INK } from "./fish.mjs";

/** dark: the bottom of the cut. mid: its walls. lit: the raised lip. chip: torn fibres. */
export const WOODS = {
  home: { dark: "#5A3316", mid: "#A56E33", lit: "#FFF0C4", chip: "#F6D592" },
  river: { dark: "#43240F", mid: "#8C5524", lit: "#FFE3AE", chip: "#E6B36C", wet: true },
  stall: { dark: "#2A1509", mid: "#6B3A1B", lit: "#EDBE86", chip: "#C98E55", wet: true },
  tet: { dark: "#5C2414", mid: "#AD5B38", lit: "#FFDDC2", chip: "#F2B48E" },
  restaurant: { dark: "#7A6445", mid: "#C0A67C", lit: "#FFFFFF", chip: "#FBF1DA" },
};
/** Half of the width at the middle, and how rough the edge is. */
const BLADES = { thep: [3.5, 0.8], tre: [6, 1.5], vang: [2.5, 0.55] };

/** The same numbers every time, so the pictures do not change between runs. */
function dice(text) {
  let state = [...text].reduce((sum, c) => Math.imul(sum ^ c.charCodeAt(0), 16777619) >>> 0, 2166136261);
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = Math.imul(state ^ (state >>> 15), state | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const f = (n) => n.toFixed(1);

/** A long thin leaf with rough sides, from -h to h. `grow` widens it. */
function leaf(sides, h, grow) {
  const at = (i, side) => `${f(side * Math.max(0.2, sides[side < 0 ? 0 : 1][i] * grow))} ${f(-h + (2 * h * i) / (sides[0].length - 1))}`;
  const n = sides[0].length;
  return `M0 ${f(-h - 3)}L${Array.from({ length: n }, (_, i) => at(i, -1)).join("L")}L0 ${f(h + 3)}L${Array.from({ length: n }, (_, i) => at(n - 1 - i, 1)).join("L")}Z`;
}

/** A cut from top to bottom. Half length 59 like the blade, or 210 for a slice. */
export function cut(wood, knife, n, long = false) {
  const { dark, mid, lit, wet } = WOODS[wood];
  const roll = dice(`${wood}${knife}${n}${long}`);
  const [half, rough] = BLADES[knife];
  const h = long ? 210 : 59;
  const steps = long ? 60 : 22;
  // The blade goes in deeper on one half.
  const deep = 0.42 + roll() * 0.2;
  const side = () =>
    Array.from({ length: steps + 1 }, (_, i) => {
      const t = i / steps;
      const taper = Math.pow(Math.sin(Math.PI * Math.pow(t, Math.log(0.5) / Math.log(deep))), 0.75);
      return half * taper + (roll() - 0.4) * rough * 1.6 * Math.min(1, taper * 2);
    });
  const sides = [side(), side()];
  const id = `${wood}${knife}${n}${long ? "l" : ""}`;
  const shine = wet ? `<path d="M${f(-half * 0.35)} ${f(-h * 0.5)}Q${f(-half * 0.1)} 0 ${f(-half * 0.3)} ${f(h * 0.35)}" fill="none" stroke="#EAFBFF" stroke-width="${f(half * 0.36)}" stroke-linecap="round" opacity=".85" stroke-dasharray="${f(h * 0.4)} ${f(h * 0.09)} ${f(h * 0.12)} ${f(h)}"/>` : "";
  return `<defs><linearGradient id="${id}"><stop offset="0" stop-color="${mid}"/><stop offset=".3" stop-color="${dark}"/><stop offset=".72" stop-color="${dark}"/><stop offset="1" stop-color="${mid}"/></linearGradient></defs>
<path d="${leaf(sides, h, 1.75)}" transform="translate(1.6 1)" fill="${dark}" opacity=".22"/>
<path d="${leaf(sides, h, 1.5)}" transform="translate(-0.9 -0.4)" fill="${lit}" opacity=".95"/>
<path d="${leaf(sides, h, 1)}" fill="url(#${id})"/>
<path d="${leaf(sides, h * 0.8, 0.42)}" fill="#1A0B04" opacity=".7"/>${shine}`;
}

/** Fibres torn out along the grain. They lie flat, whatever way the blade went. */
export function fray(wood, n) {
  const { chip, dark, lit } = WOODS[wood];
  const roll = dice(`fray${wood}${n}`);
  let out = "";
  for (let i = 0; i < 5; i++) {
    const y = -12 + i * 6 + (roll() - 0.5) * 4, side = roll() < 0.5 ? -1 : 1;
    const long = side * (9 + roll() * 17), thick = 1 + roll() * 1.5, lift = (roll() - 0.5) * 5;
    out += `<path d="M0 ${f(y - thick)}Q${f(long * 0.6)} ${f(y - thick * 0.8 + lift * 0.4)} ${f(long)} ${f(y + lift)}Q${f(long * 0.5)} ${f(y + thick + lift * 0.3)} 0 ${f(y + thick)}Z" transform="translate(1 1.6)" fill="${dark}" opacity=".35"/>
<path d="M0 ${f(y - thick)}Q${f(long * 0.6)} ${f(y - thick * 0.8 + lift * 0.4)} ${f(long)} ${f(y + lift)}Q${f(long * 0.5)} ${f(y + thick + lift * 0.3)} 0 ${f(y + thick)}Z" fill="${i % 2 ? chip : lit}"/>`;
  }
  return out;
}

/** What a chopped topping leaves behind. */
const STAINS = {
  tomato: ["#E9553B", "seeds", "#FBD27A"], chilli: ["#F07B3A", "seeds", "#FFE9A8"], lime: ["#CFE86B", "drops", "#EAF7A5"],
  ice: ["#CDF2FF", "drops", "#FFFFFF"], onion: ["#EBC6DE", "drops", "#FBE9F4"], herbs: ["#7DB94C", "bits", "#4E8E2E"],
  pepper: ["#8E7760", "specks", "#2E2119"], sauce: ["#7A3512", "drops", "#A9551F"], fish: ["#BFE6EA", "scales", "#EAF9FB"],
  cucumber: ["#BFE59A", "seeds", "#F6FAD6"], carrot: ["#F58A2C", "bits", "#FFB45E"], lotus: ["#F3DFC0", "drops", "#FFF8EA"], okra: ["#A9D67C", "seeds", "#FBFBE6"],
  taro: ["#CFE9A8", "drops", "#EDF8D6"], tofu: ["#FFF6DF", "bits", "#EBCB8E"], lemongrass: ["#C5DE7A", "bits", "#E3B4CF"], garlic: ["#FFF6E2", "bits", "#DCC3D6"],
  shallot: ["#B98CC6", "drops", "#EBD5F1"], egg: ["#FFF3CF", "drops", "#FFB81F"], mushroom: ["#FFF3DC", "bits", "#8C6A47"], shrimp: ["#BFDDE8", "drops", "#F9C9BE"],
  noodles: ["#FFFDF2", "bits", "#E9DDBF"], pineapple: ["#FFD84A", "drops", "#FFF0A0"], coconut: ["#F4FBFC", "drops", "#FFFFFF"],
};
export const STAIN_KINDS = Object.keys(STAINS);
export function stain(kind) {
  const [wash, what, bit] = STAINS[kind];
  const roll = dice(`stain${kind}`);
  const blob = (r, rough) => {
    const p = Array.from({ length: 14 }, (_, i) => {
      const a = (i / 14) * 2 * Math.PI, q = r * (1 - rough / 2 + roll() * rough);
      return [Math.cos(a) * q * 1.25, Math.sin(a) * q * 0.8];
    });
    const mid = (a, b) => `${f((a[0] + b[0]) / 2)} ${f((a[1] + b[1]) / 2)}`;
    return `M${mid(p[13], p[0])}` + p.map((q, i) => `Q${f(q[0])} ${f(q[1])} ${mid(q, p[(i + 1) % 14])}`).join("") + "Z";
  };
  let out = what === "specks" || what === "bits" ? "" : `<path d="${blob(38, 0.6)}" fill="${wash}" opacity=".5"/><path d="${blob(27, 0.5)}" fill="${wash}" opacity=".45"/>`;
  const count = { seeds: 9, drops: 7, bits: 12, specks: 26, scales: 5 }[what];
  for (let i = 0; i < count; i++) {
    const a = roll() * 2 * Math.PI, q = Math.sqrt(roll()) * 50, x = f(Math.cos(a) * q * 1.15), y = f(Math.sin(a) * q * 0.75), turn = f(roll() * 180);
    const place = `transform="translate(${x} ${y}) rotate(${turn})"`;
    if (what === "seeds") out += `<path ${place} d="M-5 0Q0 -4 5 0Q0 4 -5 0Z" fill="${bit}" stroke="#B4642A" stroke-width="1.2"/>`;
    if (what === "drops") out += `<ellipse ${place} rx="${f(2 + roll() * 4)}" ry="${f(2 + roll() * 2)}" fill="${bit}" opacity=".85"/>`;
    if (what === "bits") out += `<path ${place} d="M-6 0Q0 -5 7 -1Q2 4 -6 0Z" fill="${i % 2 ? wash : bit}"/>`;
    if (what === "specks") out += `<circle ${place} r="${f(0.9 + roll() * 1.8)}" fill="${i % 3 ? bit : wash}"/>`;
    if (what === "scales") out += `<path ${place} d="M-6 -3Q0 -8 6 -3Q7 5 0 7Q-7 5 -6 -3Z" fill="${bit}" stroke="${INK}" stroke-width="1.4" opacity=".9"/>`;
  }
  return out;
}

/** On a fish: a chop that did not go through shows pale flesh, a graze only lifts scales. */
export const wound = `<defs><linearGradient id="w"><stop offset="0" stop-color="#F3A48C"/><stop offset=".35" stop-color="#FFE7DA"/><stop offset=".6" stop-color="#FFF6EF"/><stop offset="1" stop-color="#F3A48C"/></linearGradient></defs>
<path d="M0 -60C9 -38 11 -20 9 0C11 22 8 42 0 60C-8 42 -11 22 -9 0C-11 -20 -9 -38 0 -60Z" fill="url(#w)" stroke="${INK}" stroke-width="3.6" stroke-linejoin="round"/>
<path d="M0 -44C4 -24 4 -12 2 2C4 20 3 32 0 44C-4 30 -3 16 -3 0C-4 -14 -3 -30 0 -44Z" fill="#E98A73" opacity=".55"/>
${[-34, -18, -2, 14, 30].map((y) => `<path d="M-6 ${y}Q0 ${y + 7} 6 ${y}" fill="none" stroke="#F09A82" stroke-width="2"/>`).join("")}
<path d="M12 -34Q15 -14 13 6" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" opacity=".7"/>`;
export const graze = `<path d="M-1 -30Q5 -8 1 30Q-5 6 -1 -30Z" fill="#FFE9DD" stroke="${INK}" stroke-width="2.4"/>
${[[-7, -14, -20], [8, -6, 25], [-6, 6, -30], [7, 16, 18]].map(([x, y, a]) => `<path transform="translate(${x} ${y}) rotate(${a})" d="M-4 -2Q0 -7 4 -2Q4 4 0 5Q-4 4 -4 -2Z" fill="#fff" fill-opacity=".75" stroke="${INK}" stroke-width="1.8"/>`).join("")}`;
/** A crumb of wood that flies up. Tinted in the game. */
export const crumb = `<path d="M-9 1L-3 -5L10 -2L4 4Z" fill="#fff" stroke="${INK}" stroke-width="2" stroke-linejoin="round"/>`;
