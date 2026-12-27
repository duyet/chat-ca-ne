// Secret guests, the things to find on the map, and the plate of the album.
import { INK, KINDS, body, defs, eye, tail } from "./fish.mjs";
import { PARTS } from "./parts.mjs";

const line = (d, w, c = INK, x = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${x}/>`;
const fill = (d, c, w = 4.5, x = "") => `<path d="${d}" fill="${c}" stroke="${INK}" stroke-width="${w}" stroke-linejoin="round" ${x}/>`;
const spark = (x, y, r) => `<path d="M${x} ${y - r}Q${x + r * 0.16} ${y - r * 0.16} ${x + r} ${y}Q${x + r * 0.16} ${y + r * 0.16} ${x} ${y + r}Q${x - r * 0.16} ${y + r * 0.16} ${x - r} ${y}Q${x - r * 0.16} ${y - r * 0.16} ${x} ${y - r}Z" fill="#fff"/>`;
const pearl = (x, y, r) => `<circle cx="${x}" cy="${y}" r="${r}" fill="#FFF9F2" stroke="${INK}" stroke-width="2.6"/><circle cx="${x - r * 0.3}" cy="${y - r * 0.35}" r="${r * 0.3}" fill="#fff"/><path d="M${x - r * 0.4} ${y + r * 0.5}Q${x + r * 0.4} ${y + r * 0.7} ${x + r * 0.6} ${y}" fill="none" stroke="#F0B9CF" stroke-width="2"/>`;

/**
 * Guise in GameCore/Sources/GameCore/Secret.swift: the kind, its new colours,
 * and what it wears. Nothing covers the eye, because the eye is the tell.
 */
export const GUISES = {
  golden: ["ro", { back: "#C98A12", mid: "#FFD23C", belly: "#FFFBD0", fin: "#FFB52E", finDark: "#B9770C", mark: "#A86A08" }, ({ L, H }) =>
    `<g transform="translate(${0.42 * L} ${-0.98 * H}) rotate(-6)">${fill("M-20 6L-24 -20L-10 -8L0 -28L10 -8L24 -20L20 6Z", "#FFE86B")}<circle cx="0" cy="-2" r="4.5" fill="#E4412B" stroke="${INK}" stroke-width="2.6"/></g>${spark(-0.3 * L, -0.4 * H, 13)}${spark(-0.02 * L, 0.32 * H, 9)}${spark(-0.52 * L, 0.05 * H, 8)}`],
  ghost: ["tre", { back: "#A9C7DB", mid: "#DCEEF7", belly: "#FFFFFF", fin: "#BFE3F2", finDark: "#7FB2CC", mark: "#9ABBD0" }, ({ L, H }) =>
    `${[[0.18, -1.0, 1], [-0.12, -1.02, 0.8], [-0.4, -0.78, 0.62]].map(([x, y, z]) => `<g transform="translate(${x * L} ${y * H}) scale(${z})"><path d="M0 14Q-20 6 -11 -12Q-9 -2 -3 -4Q-9 -20 6 -32Q3 -18 13 -10Q21 6 0 14Z" fill="#8FE8FF" stroke="${INK}" stroke-width="4" stroke-linejoin="round"/><path d="M1 9Q-9 4 -2 -6Q9 2 1 9Z" fill="#fff"/></g>`).join("")}`],
  pearl: ["chep", { back: "#D98BB0", mid: "#FFE3EE", belly: "#FFFFFF", fin: "#F7A8C8", finDark: "#C46A95", mark: "#D998B8" }, ({ L, H }) =>
    `${[-0.78, -0.52, -0.26, 0, 0.26, 0.52, 0.78].map((v) => pearl((0.31 - 0.07 * (1 - v * v)) * L, v * H * 0.98, 7)).join("")}<g transform="translate(${0.42 * L} ${-0.97 * H})">${fill("M-24 4Q0 -10 24 4Q22 -12 13 -9Q8 -26 0 -26Q-8 -26 -13 -9Q-22 -12 -24 4Z", "#FFD9E8", 3.6)}${pearl(0, -16, 6.5)}</g>`],
  punk: ["loc", { back: "#3C2A66", mid: "#8A5FD0", belly: "#FFE3F6", fin: "#FF4FA0", finDark: "#B0206A", mark: "#2C1C50" }, ({ L, H }) =>
    `${[0.44, 0.3, 0.16, 0.02, -0.12].map((x, i) => fill(`M${x * L - 9} ${-0.86 * H}L${x * L - 13} ${-(1.56 - 0.07 * i) * H}L${x * L + 9} ${-0.9 * H}Z`, i % 2 ? "#FFE14D" : "#57E389", 4)).join("")}
<g transform="translate(${0.5 * L} ${-0.98 * H}) rotate(8)">${fill("M-26 -8H26Q27 8 14 8Q4 8 2 -3H-2Q-4 8 -14 8Q-27 8 -26 -8Z", "#1D1A24", 4)}${line("M-20 -3L-12 4M6 -3L14 4", 3, "#8FA2B8")}</g>${line(`M${0.33 * L} ${0.62 * H}Q${0.22 * L} ${1.02 * H} ${0.1 * L} ${0.72 * H}`, 6, "#FFD23C", 'stroke-dasharray="1 9"')}`],
};

/** Runs `draw` while the kind has the guise's colours. */
function dressed(name, draw) {
  const [k, colours] = GUISES[name];
  const before = { ...KINDS[k] };
  Object.assign(KINDS[k], colours);
  const svg = draw(k, KINDS[k]);
  Object.assign(KINDS[k], before);
  return svg;
}
export const guiseBody = (name) => dressed(name, (k, size) => defs(k) + body(k) + GUISES[name][2](size));
export const guiseTail = (name) => dressed(name, (k) => defs(k) + tail(k));
export const guiseWhole = (name) => dressed(name, (k, size) => {
  const e = eye(k);
  return `${defs(k)}<g transform="translate(${-0.62 * size.L} 0)">${tail(k)}</g>${body(k)}${GUISES[name][2](size)}<g transform="translate(${e.x + e.r * 0.25} ${e.y}) scale(${e.r / 50})">${PARTS.pupil[2]}</g>`;
});

/** name: [width, height, svg around 0,0]. */
export const FINDS = {
  /* A rubber duck that drifts by the islands. */
  duck: [120, 110, `<ellipse cy="38" rx="50" ry="9" fill="#0B4A58" opacity=".4"/>${fill("M-46 4Q-50 -14 -36 -12Q-22 -6 -6 -8Q-12 -40 14 -44Q40 -42 38 -16Q36 -6 30 -2Q46 6 38 24Q30 40 -4 38Q-42 38 -46 4Z", "#FFD93D")}${fill("M-22 8Q-2 0 12 10Q8 28 -12 26Q-24 22 -22 8Z", "#FFC21F", 4)}${fill("M36 -26Q54 -26 54 -18Q48 -10 34 -14Z", "#F2762E", 4)}<circle cx="22" cy="-26" r="5" fill="${INK}"/><circle cx="24" cy="-28" r="1.8" fill="#fff"/>${line("M-34 2Q-28 -4 -20 -2", 4, "#fff", 'opacity=".8"')}`],
  /* A bottle with a letter in it. */
  bottle: [130, 90, `<ellipse cy="30" rx="54" ry="8" fill="#0B4A58" opacity=".4"/><g transform="rotate(-14)">${fill("M-50 -14Q-52 -20 -44 -20H14Q24 -20 28 -10H46V10H28Q24 20 14 20H-44Q-52 20 -50 14Z", "#BFF0DE", 5, 'fill-opacity=".85"')}${fill("M-36 -9H8V9H-36Z", "#FFF3D0", 3.6)}${line("M-28 -3H-2M-28 3H-10", 3, "#B98147")}${fill("M44 -8H58V8H44Z", "#C98A48", 4)}${line("M-40 -14H4", 3.6, "#fff", 'opacity=".9"')}</g>`],
  /* For the album: a blue-and-white plate, seen from a little above. */
  plate: [300, 200, `<defs><radialGradient id="p" cx=".42" cy=".34" r=".8"><stop offset="0" stop-color="#fff"/><stop offset="1" stop-color="#D3E0E6"/></radialGradient></defs><ellipse cy="12" rx="142" ry="84" fill="${INK}" opacity=".2"/><ellipse rx="140" ry="84" fill="url(#p)" stroke="${INK}" stroke-width="6"/><ellipse rx="106" ry="60" fill="#fff" stroke="#C2D2DA" stroke-width="4"/>${Array.from({ length: 20 }, (_, i) => { const a = (i * Math.PI) / 10; return `<path d="M0 -7Q7 0 0 7Q-7 0 0 -7Z" transform="translate(${Math.cos(a) * 123} ${Math.sin(a) * 72}) rotate(${i * 18})" fill="#2F6FB0"/>`; }).join("")}`],
  /* Night: only the middle is clear. The game lays it over the board. */
  night: [512, 512, `<defs><radialGradient id="n"><stop offset="0" stop-color="#070B22" stop-opacity="0"/><stop offset=".17" stop-color="#070B22" stop-opacity=".04"/><stop offset=".34" stop-color="#070B22" stop-opacity=".8"/><stop offset="1" stop-color="#070B22" stop-opacity=".86"/></radialGradient></defs><rect x="-256" y="-256" width="512" height="512" fill="url(#n)"/>`],
};
