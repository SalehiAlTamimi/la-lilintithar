// A* on the factory grid. Used by the robot AI (M2) and later chase hours.
import { MAP, COLS, ROWS, cellAt, walkable, heightAt, toCell, baseHeight } from './factoryLayout.js';
import { CELL } from '../config.js';

const PASSABLE = new Set(['.', 'H', 'B', 'M', 'L', 's', 'c', 'R']);
export const canStand = ch => PASSABLE.has(ch);

export function buildNav() {
  const nodes = []; const idx = new Int32Array(COLS * ROWS).fill(-1);
  for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
    const ch = cellAt(c, r); if (!canStand(ch)) continue;
    idx[r * COLS + c] = nodes.length;
    nodes.push({ c, r, ch, x: c * CELL + CELL / 2, z: r * CELL + CELL / 2, h: baseHeight(ch) });
  }
  const neigh = nodes.map(() => []);
  const dirs = [[1, 0], [-1, 0], [0, 1], [0, -1]];
  nodes.forEach((n, i) => {
    for (const [dc, dr] of dirs) {
      const j = (n.r + dr) >= 0 && (n.r + dr) < ROWS ? idx[(n.r + dr) * COLS + (n.c + dc)] : -1;
      if (j < 0) continue;
      const m = nodes[j], dh = Math.abs(heightAt(m.x, m.z) - heightAt(n.x, n.z));
      // allow stairs (graded) and small steps; block 5 m mezzanine drops
      if (n.ch === 's' || m.ch === 's' || dh < 0.9) neigh[i].push(j);
    }
  });
  return { nodes, idx, neigh };
}

export function nodeAt(nav, x, z) {
  const [c, r] = toCell(x, z);
  if (r < 0 || r >= ROWS || c < 0 || c >= COLS) return -1;
  return nav.idx[r * COLS + c];
}

export function astar(nav, a, b) {
  if (a < 0 || b < 0) return [];
  if (a === b) return [a];
  const N = nav.nodes.length, came = new Int32Array(N).fill(-1), g = new Float32Array(N).fill(1e9);
  const open = [a]; g[a] = 0;
  const h = i => { const n = nav.nodes[i], t = nav.nodes[b]; return Math.abs(n.c - t.c) + Math.abs(n.r - t.r); };
  const inOpen = new Uint8Array(N); inOpen[a] = 1;
  while (open.length) {
    let bi = 0, bv = 1e15;
    for (let k = 0; k < open.length; k++) { const f = g[open[k]] + h(open[k]); if (f < bv) { bv = f; bi = k; } }
    const i = open.splice(bi, 1)[0]; inOpen[i] = 0;
    if (i === b) {
      const path = []; let x = b; while (x !== -1) { path.push(x); if (x === a) break; x = came[x]; } path.reverse(); return path;
    }
    for (const j of nav.neigh[i]) {
      const ng = g[i] + 1;
      if (ng < g[j]) { g[j] = ng; came[j] = i; if (!inOpen[j]) { open.push(j); inOpen[j] = 1; } }
    }
  }
  return [];
}

export function pathWorld(nav, path) { return path.map(i => nav.nodes[i]); }
