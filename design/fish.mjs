// The five fish, drawn from numbers. Body units match GameCore: a fish is
// 2 * L long and 2 * H high, its centre is 0,0 and it faces right.
export const INK = "#3B2116";

export const KINDS = {
  ro: { L: 80, H: 46, back: "#6F8B34", mid: "#A9BF55", belly: "#FBEFB4", fin: "#E8893A", finDark: "#C4602A", mark: "#4F6A25" },
  loc: { L: 125, H: 38, back: "#6B4320", mid: "#B98345", belly: "#FFEFC6", fin: "#D08A3E", finDark: "#8A5222", mark: "#4A2C16" },
  tre: { L: 105, H: 40, back: "#4B5678", mid: "#7F8BB0", belly: "#F1ECF7", fin: "#9C86C4", finDark: "#6C5A97", mark: "#39425F" },
  chep: { L: 100, H: 56, back: "#E2661F", mid: "#FF9F3F", belly: "#FFF0C4", fin: "#F2553B", finDark: "#BF3425", mark: "#C24F14" },
  ho: { L: 165, H: 82, back: "#226E7E", mid: "#4FAFB4", belly: "#E9F8E6", fin: "#F07A62", finDark: "#B94C40", mark: "#1B5663" },
};
const tube = (k) => k === "loc" || k === "tre";
export const eye = (k) => {
  const { L, H } = KINDS[k];
  const r = { ro: 0.36, loc: 0.46, tre: 0.38, chep: 0.32, ho: 0.27 }[k] * H;
  return { x: 0.62 * L, y: -0.28 * H, r };
};

// The top edge of the body from nose to tail; the bottom mirrors it.
function curves(k) {
  const { L, H } = KINDS[k];
  const s = tube(k) ? 0.5 : 0.38;
  return [
    [[0.98 * L, 0], [0.98 * L, -0.66 * H], [0.68 * L, -H], [0.2 * L, -H]],
    [[0.2 * L, -H], [-0.2 * L, -H], [-0.45 * L, -s * H], [-0.68 * L, -0.24 * H]],
  ];
}
const bez = (c, t) => [0, 1].map((i) => (1 - t) ** 3 * c[0][i] + 3 * (1 - t) ** 2 * t * c[1][i] + 3 * (1 - t) * t * t * c[2][i] + t ** 3 * c[3][i]);
/** Half the height of the body at x. */
export function halfAt(k, x) {
  let best = [1e9, 0];
  for (const c of curves(k))
    for (let t = 0; t <= 1; t += 0.01) {
      const [px, py] = bez(c, t);
      if (Math.abs(px - x) < best[0]) best = [Math.abs(px - x), -py];
    }
  return best[1];
}
export function bodyPath(k) {
  const [a, b] = curves(k);
  const p = (q, m = 1) => `${q[0].toFixed(1)} ${(q[1] * m).toFixed(1)}`;
  return `M${p(a[0])}C${p(a[1])} ${p(a[2])} ${p(a[3])}C${p(b[1])} ${p(b[2])} ${p(b[3])}L${p(b[3], -1)}C${p(b[2], -1)} ${p(b[1], -1)} ${p(b[0], -1)}C${p(a[2], -1)} ${p(a[1], -1)} ${p(a[0])}Z`;
}

const line = (d, w, c = INK, extra = "") => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${extra}/>`;
const fill = (d, c, extra = "") => `<path d="${d}" fill="${c}" ${extra}/>`;

export function defs(k) {
  const c = KINDS[k];
  return `<defs>
<linearGradient id="skin" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${c.back}"/><stop offset=".42" stop-color="${c.mid}"/><stop offset=".62" stop-color="${c.mid}"/><stop offset=".78" stop-color="${c.belly}"/><stop offset="1" stop-color="${c.belly}"/></linearGradient>
<linearGradient id="fin" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${c.fin}"/><stop offset="1" stop-color="${c.finDark}"/></linearGradient>
<radialGradient id="flesh"><stop offset="0" stop-color="#FFF4EA"/><stop offset=".7" stop-color="#FFDCCB"/><stop offset="1" stop-color="#FFC3AC"/></radialGradient>
<filter id="soft" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${c.H * 0.1}"/></filter>
<clipPath id="body"><path d="${bodyPath(k)}"/></clipPath></defs>`;
}

/** Drawn with its root at 0,0 so the game can wag it. */
export function tail(k) {
  const { L, H } = KINDS[k];
  const x = (v) => (v * L).toFixed(1), y = (v) => (v * H).toFixed(1);
  const d = tube(k)
    ? `M${x(0.08)} ${y(-0.26)}Q${x(-0.4)} ${y(-1.05)} ${x(-0.36)} 0Q${x(-0.4)} ${y(1.05)} ${x(0.08)} ${y(0.26)}Z`
    : `M${x(0.08)} ${y(-0.24)}Q${x(-0.12)} ${y(-0.75)} ${x(-0.4)} ${y(-1.02)}Q${x(-0.32)} ${y(-0.4)} ${x(-0.2)} 0Q${x(-0.32)} ${y(0.4)} ${x(-0.4)} ${y(1.02)}Q${x(-0.12)} ${y(0.75)} ${x(0.08)} ${y(0.24)}Z`;
  const rays = [-0.55, -0.25, 0.25, 0.55].map((v) => line(`M${x(-0.04)} ${y(v * 0.3)}L${x(tube(k) ? -0.27 : -0.24)} ${y(v)}`, 2.5, KINDS[k].finDark, 'opacity=".7"')).join("");
  return fill(d, "url(#fin)") + rays + line(d, 5);
}

function fins(k) {
  const { L, H } = KINDS[k];
  const p = (a, b) => `${(a * L).toFixed(1)} ${(b * H).toFixed(1)}`;
  let top, bottom;
  if (tube(k)) {
    top = `M${p(0.3, -0.85)}Q${p(0.2, -1.5)} ${p(0.02, -1.42)}T${p(-0.28, -1.12)}T${p(-0.62, -0.62)}L${p(-0.62, -0.2)}Z`;
    bottom = `M${p(0.02, 0.9)}Q${p(-0.06, 1.36)} ${p(-0.24, 1.18)}T${p(-0.62, 0.6)}L${p(-0.6, 0.2)}Z`;
  } else {
    top = `M${p(0.42, -0.8)}L${p(0.3, -1.38)}L${p(0.17, -1.12)}L${p(0.08, -1.46)}L${p(-0.04, -1.12)}L${p(-0.14, -1.32)}L${p(-0.24, -0.98)}L${p(-0.36, -1.02)}L${p(-0.48, -0.4)}Z`;
    bottom = `M${p(0.02, 0.85)}Q${p(-0.18, 1.42)} ${p(-0.36, 1.26)}Q${p(-0.3, 0.9)} ${p(-0.44, 0.4)}Z`;
  }
  return [top, bottom].map((d) => fill(d, "url(#fin)") + line(d, 5, INK, 'stroke-linejoin="round"')).join("");
}

function marks(k) {
  const { L, H, mark } = KINDS[k];
  let s = "";
  if (k === "ro")
    for (const x of [0.22, -0.02, -0.26, -0.48]) s += `<path d="M${x * L - 8} ${-H * 1.1}Q${x * L + 10} ${-H * 0.3} ${x * L - 2} ${H * 0.3}Q${x * L - 14} ${-H * 0.3} ${x * L - 8} ${-H * 1.1}" fill="${mark}" opacity=".62"/>`;
  if (k === "loc")
    for (const [x, y, r] of [[0.3, -0.42, 15], [0.1, -0.2, 18], [-0.1, -0.48, 15], [-0.24, -0.08, 14], [-0.42, -0.3, 12], [-0.58, -0.02, 8], [0.2, 0.18, 8], [-0.06, 0.22, 7]])
      s += `<path d="M${x * L - r} ${y * H}q${r * 0.6} ${-r * 0.9} ${r * 1.1} ${-r * 0.35}t${r * 0.9} ${r * 0.6}q${-r * 0.6} ${r * 0.8} ${-r} ${r * 0.35}t${-r} ${-r * 0.6}" fill="${mark}" opacity=".7"/>`;
  if (k === "tre")
    for (const [x, y, r] of [[0.24, -0.5, 6], [0.08, -0.3, 4], [-0.08, -0.55, 6], [-0.26, -0.24, 5], [-0.42, -0.34, 4], [0.14, -0.72, 3.5], [-0.2, -0.62, 3.5]]) s += `<circle cx="${x * L}" cy="${y * H}" r="${r}" fill="${mark}" opacity=".6"/>`;
  if (k === "chep" || k === "ho") {
    const g = k === "ho" ? 31 : 21;
    for (let row = -3; row <= 1; row++)
      for (let col = 0; col < 9; col++) {
        const x = 0.26 * L - col * g - (row % 2 ? g / 2 : 0), y = row * g * 0.78 + 4;
        if (Math.abs(y) + g * 0.5 > halfAt(k, x - g / 2) || x < -0.62 * L) continue;
        s += `<path d="M${x} ${y - g * 0.5}A${g * 0.5} ${g * 0.5} 0 0 0 ${x} ${y + g * 0.5}" fill="#fff" fill-opacity=".13" stroke="${mark}" stroke-width="2.6" stroke-linecap="round" opacity=".75"/>`;
      }
  }
  return s;
}

function face(k) {
  const { L, H, finDark } = KINDS[k];
  const e = eye(k);
  const p = (a, b) => `${(a * L).toFixed(1)} ${(b * H).toFixed(1)}`;
  let s = line(`M${p(0.36, -0.62)}Q${p(0.24, 0)} ${p(0.36, 0.62)}`, 3.5, INK, 'opacity=".45"');
  // Side fin.
  const f = `M${p(0.26, 0.12)}Q${p(-0.1, 0.02)} ${p(-0.12, 0.56)}Q${p(0.14, 0.78)} ${p(0.26, 0.12)}Z`;
  s += fill(f, "url(#fin)") + line(`M${p(0.16, 0.24)}L${p(-0.02, 0.5)}`, 2.5, finDark) + line(f, 4.5);
  s += `<ellipse cx="${0.58 * L}" cy="${0.36 * H}" rx="${H * 0.2}" ry="${H * 0.12}" fill="#FF7F6B" opacity=".55"/>`;
  if (k === "tre") for (const [x, y] of [[1.2, -0.55], [1.24, 0.18], [1.12, 0.85]]) s = line(`M${p(0.9, 0.12)}Q${p(1.12, y * 0.2 + 0.1)} ${p(x, y)}`, 5) + s;
  // Smile.
  const m = { ro: [0.93, 0.2, 0.74, 0.34], loc: [0.9, 0.2, 0.66, 0.42], tre: [0.96, 0.14, 0.72, 0.36], chep: [0.94, 0.16, 0.78, 0.32], ho: [0.94, 0.14, 0.72, 0.34] }[k];
  s += line(`M${p(m[0], m[1])}Q${p((m[0] + m[2]) / 2 + 0.03, m[3] + 0.26)} ${p(m[2], m[3])}`, k === "ho" ? 6.5 : 4.5);
  if (k === "loc") s += `<path d="M${p(0.83, 0.42)}l3 -9l7 5Z" fill="#fff" stroke="${INK}" stroke-width="2.5" stroke-linejoin="round"/>`;
  s += `<circle cx="${e.x}" cy="${e.y}" r="${e.r}" fill="#fff" stroke="${INK}" stroke-width="5"/>`;
  if (k === "loc") {
    // The hero has taken a few hits: a plaster behind the eye.
    s += `<g transform="translate(${0.4 * L} ${-0.5 * H}) rotate(-28)"><rect x="-17" y="-7" width="34" height="14" rx="7" fill="#FBD3A8" stroke="${INK}" stroke-width="3"/><rect x="-6" y="-5.5" width="12" height="11" fill="#F2B27C"/></g>`;
  }
  if (k === "ho") s += line(`M${p(0.47, -0.62)}L${p(0.74, -0.5)}`, 9);
  return s;
}

/** The boss wears a nón lá. */
function hat(k) {
  if (k !== "ho") return "";
  const { L, H } = KINDS[k];
  const p = (a, b) => `${(a * L).toFixed(1)} ${(b * H).toFixed(1)}`;
  let s = `<path d="M${p(0.2, -0.86)}L${p(0.56, -1.66)}L${p(0.98, -0.62)}Q${p(0.56, -0.52)} ${p(0.2, -0.86)}Z" fill="#F6DF9C" stroke="${INK}" stroke-width="5.5" stroke-linejoin="round"/>`;
  s += `<path d="M${p(0.56, -1.66)}L${p(0.98, -0.62)}Q${p(0.8, -0.56)} ${p(0.68, -0.57)}Z" fill="#D9B766" opacity=".6"/>`;
  for (const x of [0.32, 0.46, 0.62, 0.8]) s += line(`M${p(0.56, -1.58)}L${p(x, -0.7)}`, 2, "#B98F44", 'opacity=".8"');
  return s;
}

const shine = (k) => {
  const { L, H } = KINDS[k];
  return `<g clip-path="url(#body)"><ellipse cx="${-0.02 * L}" cy="${-0.66 * H}" rx="${0.5 * L}" ry="${0.13 * H}" fill="#fff" opacity=".42" filter="url(#soft)"/><path d="M${-0.7 * L} ${H * 0.45}Q${0.1 * L} ${H * 1.05} ${L} ${H * 0.3}V${H * 1.2}H${-0.7 * L}Z" fill="${KINDS[k].back}" opacity=".3" filter="url(#soft)"/></g>`;
};

const skin = (k) => fill(bodyPath(k), "url(#skin)") + `<g clip-path="url(#body)">${marks(k)}</g>` + shine(k) + line(bodyPath(k), 5.5);

/** Everything but the tail, the pupil and the other eye states. */
export const body = (k) => fins(k) + skin(k) + face(k) + hat(k);

const cutFace = (k, x) => {
  const h = halfAt(k, x);
  const w = h * 0.34;
  return `<ellipse cx="${x}" cy="0" rx="${w}" ry="${h}" fill="url(#flesh)" stroke="${INK}" stroke-width="5"/><ellipse cx="${x}" cy="0" rx="${w * 0.55}" ry="${h * 0.6}" fill="none" stroke="#F7AE95" stroke-width="3"/><ellipse cx="${x}" cy="0" rx="${w * 0.24}" ry="${h * 0.16}" fill="#fff" stroke="${INK}" stroke-width="2.5"/>`;
};
export function head(k) {
  const { L, H } = KINDS[k];
  const x = 0.42 * L;
  const e = eye(k);
  const closed = `<circle cx="${e.x}" cy="${e.y}" r="${e.r}" fill="#fff" stroke="${INK}" stroke-width="5"/>` + line(`M${e.x - e.r * 0.55} ${e.y + e.r * 0.2}Q${e.x} ${e.y - e.r * 0.7} ${e.x + e.r * 0.55} ${e.y + e.r * 0.2}`, 5);
  return `<clipPath id="h"><rect x="${x}" y="${-2 * H}" width="${2 * L}" height="${4 * H}"/></clipPath><g clip-path="url(#h)">${skin(k)}${face(k)}</g>` + closed + cutFace(k, x) + hat(k);
}
export function rump(k) {
  const { L, H } = KINDS[k];
  const x = -0.34 * L;
  return `<g transform="translate(${-0.62 * L} 0)">${tail(k)}</g><clipPath id="r"><rect x="${-2 * L}" y="${-2 * H}" width="${2 * L + x}" height="${4 * H}"/></clipPath><g clip-path="url(#r)">${skin(k)}</g>` + cutFace(k, x);
}
/** A round slice, a little from the side, like a wooden toy. */
export function slice(k) {
  const { H, back, mid } = KINDS[k];
  const r = H * 0.8;
  return `<path d="M${-r * 0.2} ${-r}H${r * 0.12}A${r * 0.86} ${r} 0 0 1 ${r * 0.12} ${r}H${-r * 0.2}Z" fill="${back}" stroke="${INK}" stroke-width="5"/>
<ellipse cx="${-r * 0.12}" cy="0" rx="${r * 0.86}" ry="${r}" fill="${mid}" stroke="${INK}" stroke-width="5"/>
<ellipse cx="${-r * 0.12}" cy="0" rx="${r * 0.68}" ry="${r * 0.81}" fill="url(#flesh)"/>
<ellipse cx="${-r * 0.12}" cy="0" rx="${r * 0.42}" ry="${r * 0.5}" fill="none" stroke="#F7AE95" stroke-width="4"/>
<path d="M${-r * 0.12} ${-r * 0.72}V${-r * 0.2}M${-r * 0.12} ${r * 0.2}V${r * 0.72}" stroke="#F7AE95" stroke-width="3" stroke-linecap="round"/>
<circle cx="${-r * 0.12}" cy="0" r="${r * 0.15}" fill="#fff" stroke="${INK}" stroke-width="3"/>
<path d="M${-r * 0.62} ${-r * 0.4}Q${-r * 0.5} ${-r * 0.66} ${-r * 0.3} ${-r * 0.74}" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".8"/>`;
}
