// The level map: five islands in the river, one for each place. It is put
// together from the scenery pictures, so draw those first. The water behind it
// is a plain gradient in LevelsView.swift, because screens differ in shape.
import { INK } from "./fish.mjs";

/** LevelsView.swift places its buttons with the same numbers. */
export const ISLANDS = [
  ["home", 150, 400], ["river", 475, 340], ["stall", 800, 400], ["tet", 1125, 340], ["restaurant", 1450, 400],
];
/** For a window that is higher than wide: 900 by 1300. */
export const TALL = [
  ["home", 220, 230], ["river", 680, 230], ["stall", 450, 650], ["tet", 220, 1070], ["restaurant", 680, 1070],
];
/** Four levels on each island, two rows of two, from the bottom left. */
const NODE = { x: 62, low: 126, high: 16 };

const shore = (grow) => {
  const w = 122 + grow, h = 182 + grow;
  return `M${-w} ${-h * 0.2}C${-w * 1.02} ${-h * 0.8} ${-w * 0.7} ${-h * 1.02} ${-w * 0.1} ${-h}S${w * 0.96} ${-h * 0.92} ${w} ${-h * 0.3}S${w * 0.98} ${h * 0.86} ${w * 0.4} ${h}S${-w * 0.98} ${h * 0.9} ${-w} ${-h * 0.2}Z`;
};

export function map(assets, islands = ISLANDS, width = 1600, height = 738) {
  const picture = (name) => `file://${assets}${name}.imageset/${name}.png`;
  let seed = 5;
  const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  let s = `<defs><filter id="b"><feGaussianBlur stdDeviation="9"/></filter></defs>`;
  for (let i = 0; i < 90; i++) {
    const x = rand() * width, y = rand() * height, w = 36 + rand() * 60;
    // Waves fade out before the edge, because the screen goes on beyond it.
    const edge = Math.max(0, Math.min(1, (Math.min(x, y, width - x - w, height - y) - 12) / 90));
    s += `<path d="M${x} ${y}q${w / 4} -9 ${w / 2} 0t${w / 2} 0" fill="none" stroke="#D6F6F2" stroke-width="4" stroke-linecap="round" opacity="${(0.2 + rand() * 0.3) * edge}"/>`;
  }
  // Stepping stones from one island to the next.
  for (let i = 0; i < 4; i++) {
    const [, x, y] = islands[i], [, X, Y] = islands[i + 1];
    // Down to the next row they start and end in the middle of an island.
    const side = Y - y > 300 ? 0 : NODE.x;
    const a = [x + side, y + NODE.high], b = [X - side, Y + (side ? NODE.low : 0)], sag = i % 2 ? -46 : 46;
    for (let t = 0.36; t < 0.7; t += 0.15) {
      const px = a[0] + (b[0] - a[0]) * t, py = a[1] + (b[1] - a[1]) * t + sag * Math.sin(t * Math.PI);
      s += `<ellipse cx="${px}" cy="${py + 5}" rx="13" ry="9" fill="#0B4A58" opacity=".45"/><ellipse cx="${px}" cy="${py}" rx="13" ry="9" fill="#FFF3D9" stroke="${INK}" stroke-width="4"/>`;
    }
  }
  for (const [name, x, y] of islands)
    s += `<g transform="translate(${x} ${y})"><clipPath id="i-${name}"><path d="${shore(0)}"/></clipPath>
<path d="${shore(6)}" transform="translate(0 16)" fill="#083B47" opacity=".5" filter="url(#b)"/>
<path d="${shore(26)}" fill="#E9FBF8" opacity=".32"/><path d="${shore(13)}" transform="translate(0 7)" fill="#B98147" stroke="${INK}" stroke-width="5"/><path d="${shore(11)}" fill="#F3D59A" stroke="${INK}" stroke-width="5"/>
<g clip-path="url(#i-${name})"><image href="${picture(`${name}-back`)}" x="-404" y="-425" width="850" height="850"/></g>
<path d="${shore(0)}" fill="none" stroke="${INK}" stroke-width="4.5"/>
<image href="${picture(`${name}-board`)}" x="-122" y="-158" width="244" height="102"/></g>`;
  return s;
}
