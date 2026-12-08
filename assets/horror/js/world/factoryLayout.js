// ASCII layout — one char = one 4 m cell. Drives geometry, collision, minimap, CCTV placement (and later robot A*).
// A big Soviet-style plant: main production hall "Цех №3" (16 m roof) with a north mezzanine (catwalks + the
// windowed security room looking down on the hall), a boiler/furnace hall "Котельная" (12 m roof) to the south,
// the canteen to the west, a locker room, and only a few short service corridors. Few dead ends (two loops).
//  #  solid           H  main production hall (floor 0)     B  boiler / furnace hall (floor 0)
//  M  mess hall       .  service corridor                    L  locker room
//  c  steel catwalk (floor UPPER, railing toward the hall)   s  steel stairs (rising north)
//  R  security room (floor UPPER, windows onto the hall)     X  huge exit door (closed until 5 AM — M4)
import { CELL } from '../config.js';

export const MAP = [
  '##########################',
  '#########RRRR#############',
  '#####ccccRRRRcccccccc#####',
  '#####sHHHHHHHHHHHHHHs#####',
  '#MMM#sHHHHHHHHHHHHHHs#####',
  '#MMM#HHHHHHHHHHHHHHHH#####',
  '#MMM#HHHHHHHHHHHHHHHHX####',
  '#MMM.HHHHHHHHHHHHHHHHX####',
  '#MMM#HHHHHHHHHHHHHHHH#####',
  '#MMM#HHHHHHHHHHHHHHHH#####',
  '##.##HHHHHHHHHHHHHHHH#####',
  '##.##HHHHHHHHHHHHHHHH#####',
  '##.#########.#####.#######',
  '##.#########.#####.#######',
  '##.#####BBBBBBBBBBBB######',
  '##.##LL.BBBBBBBBBBBB######',
  '##...LL#BBBBBBBBBBBB######',
  '########BBBBBBBBBBBB######',
  '########BBBBBBBBBBBB######',
  '##########################',
];
export const COLS = MAP[0].length, ROWS = MAP.length;
export const UPPER = 5.0; // mezzanine / security-room floor height

// Stairs: cells rising toward north (-z). from/to = floor heights at the south/north edges.
export const STAIRS = { '5,4': [0, UPPER / 2], '5,3': [UPPER / 2, UPPER], '20,4': [0, UPPER / 2], '20,3': [UPPER / 2, UPPER] };

const CEIL = { '.': 4.6, H: 16, B: 12, M: 6, L: 4.2, s: 16, c: 16, R: UPPER + 3.4, X: 16 };

export const cellAt = (c, r) => (r < 0 || r >= ROWS || c < 0 || c >= COLS) ? '#' : MAP[r][c];
export const walkable = ch => ch !== '#' && ch !== 'X';
export const elevated = ch => ch === 'R' || ch === 'c';
export const ceilOf = ch => CEIL[ch] ?? 4.6;
export const cellCenter = (c, r) => [c * CELL + CELL / 2, r * CELL + CELL / 2];
export const toCell = (x, z) => [Math.floor(x / CELL), Math.floor(z / CELL)];
export function baseHeight(ch) { return elevated(ch) ? UPPER : 0; }

// Floor height at a world point (ramps on stairs).
export function heightAt(x, z) {
  const [c, r] = toCell(x, z), ch = cellAt(c, r);
  if (ch === 's') {
    const [a, b] = STAIRS[c + ',' + r]; const t = Math.min(1, Math.max(0, ((r + 1) * CELL - z) / CELL));
    return a + (b - a) * t;
  }
  return baseHeight(ch);
}
// Floor height of a cell at one of its edges: side = 'N','S','E','W' (null = varies → blocked)
export function edgeHeight(c, r, side) {
  const ch = cellAt(c, r);
  if (ch === 's') { const [a, b] = STAIRS[c + ',' + r]; if (side === 'N') return b; if (side === 'S') return a; return null; }
  return baseHeight(ch);
}

// Named spots (world coords) for spawning / tests.  yaw 0 = facing north (-z), +π/2 = west.
export const SPOTS = {
  messSeat:   { x: 13.3, z: 27, yaw: Math.PI / 2 },
  messHall:   { x: 14.6, z: 38.5, yaw: 0.35 },
  hallWide:   { x: 25, z: 45, yaw: -0.93 },
  stairsBase: { x: 27.5, z: 23.5, yaw: 0.55 },
  catwalk:    { x: 66, z: 10.2, yaw: Math.PI / 2 },
  security:   { x: 44, z: 6.5, yaw: Math.PI },
  securityWindow: { x: 45.5, z: 10.4, yaw: Math.PI - 0.25 },
  pipe:       { x: 34, z: 46.6, yaw: Math.PI },
  pipeView:   { x: 39.5, z: 42.5, yaw: 2.35 },
  boilerHall: { x: 56, z: 74, yaw: 0.2 },
  westCorr:   { x: 10, z: 46, yaw: Math.PI },
  corridor:   { x: 50, z: 50, yaw: Math.PI },
};
