// "Director" brain: always knows the player's area, never the exact tile. Periodically hands the robot
// a nearby cell to walk toward (Alien: Isolation style). Menace rises when the player is still, fixing,
// or in the security room, and is spent to push the robot closer.
import { nodeAt, astar } from '../world/nav.js';
import { toCell } from '../world/factoryLayout.js';

export class Director {
  constructor(nav) {
    this.nav = nav; this.menace = 0; this.acc = 0; this.hint = -1; this.interval = 10;
  }
  update(dt, player, hourFrac) {
    // hourFrac: 0 at 2:00, 1 at 3:00, 2 at 4:00...
    this.acc += dt;
    const still = player.stats.speed < 0.2;
    this.menace = Math.min(1, this.menace + dt * (still ? 0.04 : 0.015) + (hourFrac > 1 ? 0.01 * dt : 0));
    if (this.acc < this.interval) return this.hint;
    this.acc = 0; this.interval = 8 + Math.random() * 7;
    const pi = nodeAt(this.nav, player.pos.x, player.pos.z);
    if (pi < 0) return this.hint;
    // pick a cell in a ring around the player, never the player's own cell
    const radius = Math.max(2, 6 - Math.floor(this.menace * 4)); // closer as menace rises
    const cands = [];
    for (let k = 0; k < this.nav.nodes.length; k++) {
      const n = this.nav.nodes[k], p = this.nav.nodes[pi];
      const d = Math.abs(n.c - p.c) + Math.abs(n.r - p.r);
      if (d >= 2 && d <= radius + 2) cands.push(k);
    }
    if (cands.length) this.hint = cands[Math.floor(Math.random() * cands.length)];
    return this.hint;
  }
}
