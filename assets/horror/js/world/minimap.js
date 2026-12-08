// 2D minimap, lower-left, mostly transparent so it never hides the view. Red player dot pulses.
import { MAP, COLS, ROWS, cellAt, walkable } from './factoryLayout.js';
import { CELL } from '../config.js';

export class Minimap {
  constructor(el) {
    this.el = el; this.cv = el.querySelector('canvas'); this.g = this.cv.getContext('2d'); this.t = 0;
    this.base = document.createElement('canvas'); this.resize();
  }
  resize() {
    const cssW = this.el.clientWidth || 150, dpr = Math.min(2, devicePixelRatio || 1);
    this.scale = cssW / (COLS * CELL); const cssH = ROWS * CELL * this.scale;
    this.el.style.height = cssH + 'px';
    for (const c of [this.cv, this.base]) { c.width = cssW * dpr; c.height = cssH * dpr; }
    this.cv.style.width = cssW + 'px'; this.cv.style.height = cssH + 'px'; this.dpr = dpr;
    const g = this.base.getContext('2d'), s = this.scale * dpr * CELL; g.clearRect(0, 0, this.base.width, this.base.height);
    for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
      const ch = cellAt(c, r); if (!walkable(ch)) { if (ch === 'X') { g.fillStyle = 'rgba(255,200,60,0.55)'; g.fillRect(c * s + s * 0.6, r * s, s * 0.3, s); } continue; }
      g.fillStyle = ch === 'R' ? 'rgba(120,200,255,0.38)' : ch === 'c' ? 'rgba(150,190,220,0.26)' : ch === 's' ? 'rgba(230,230,230,0.34)' : (ch === 'H' || ch === 'B') ? 'rgba(210,205,195,0.17)' : 'rgba(220,220,210,0.24)';
      g.fillRect(c * s, r * s, s + 0.5, s + 0.5);
    }
  }
  draw(dt, player, pipes, extra = {}) {
    this.t += dt; const g = this.g, k = this.scale * this.dpr;
    g.clearRect(0, 0, this.cv.width, this.cv.height); g.drawImage(this.base, 0, 0);
    for (const p of pipes.list) {
      const px = p.def.x * k, pz = p.def.z * k;
      if (p.broken) {
        if (Math.sin(this.t * 7) > -0.2) { g.fillStyle = '#ffae2a'; g.beginPath(); g.arc(px, pz, 3.0 * this.dpr, 0, 7); g.fill(); }
        g.strokeStyle = '#ffae2a'; g.lineWidth = 1.2 * this.dpr; g.beginPath(); g.arc(px, pz, 4.2 * this.dpr, 0, 7); g.stroke();
      } else {
        g.fillStyle = 'rgba(160,200,220,0.85)'; g.beginPath(); g.arc(px, pz, 2.0 * this.dpr, 0, 7); g.fill();
        g.strokeStyle = 'rgba(200,230,255,0.7)'; g.lineWidth = 1 * this.dpr; g.beginPath(); g.arc(px, pz, 3.2 * this.dpr, 0, 7); g.stroke();
      }
    }
    if (extra.fires) for (const f of extra.fires) { if (f.grow < 0.05) continue; g.fillStyle = `rgba(255,${110 + 60 * Math.sin(this.t * 9 + f.x)},20,0.8)`; g.beginPath(); g.arc(f.x * k, f.z * k, Math.max(2, f.r * k * 0.8), 0, 7); g.fill(); }
    if (extra.exit) { // exit door (5 AM): pulsing green bar + ring
      const pul = 0.5 + 0.5 * Math.sin(this.t * 5), ex = 84 * k, ez = 28 * k; g.fillStyle = `rgba(80,255,140,${0.55 + 0.45 * pul})`; g.fillRect(ex - 2 * this.dpr, 24 * k, 4 * this.dpr, 8 * k);
      g.strokeStyle = `rgba(120,255,160,${0.9 - 0.6 * pul})`; g.lineWidth = 1.5 * this.dpr; g.beginPath(); g.arc(ex, ez, (6 + 8 * pul) * this.dpr, 0, 7); g.stroke();
    }
    if (extra.robot && extra.robot.visible) {
      const rx = extra.robot.x * k, rz = extra.robot.z * k;
      g.fillStyle = '#5a1020'; g.beginPath(); g.arc(rx, rz, 2.8 * this.dpr, 0, 7); g.fill();
      g.fillStyle = '#ff3040'; g.beginPath(); g.arc(rx, rz, 1.5 * this.dpr, 0, 7); g.fill();
    }
    const x = player.pos.x * k, z = player.pos.z * k, pulse = 0.5 + 0.5 * Math.sin(this.t * 4.2);
    // facing wedge
    const a = -player.yaw - Math.PI / 2; g.fillStyle = 'rgba(255,60,50,0.22)'; g.beginPath(); g.moveTo(x, z); g.arc(x, z, 14 * this.dpr, a - 0.45, a + 0.45); g.fill();
    g.fillStyle = 'rgba(255,40,30,0.35)'; g.beginPath(); g.arc(x, z, (3.5 + 3.5 * pulse) * this.dpr, 0, 7); g.fill();
    g.fillStyle = '#ff2a1e'; g.beginPath(); g.arc(x, z, (2.2 + 1.2 * pulse) * this.dpr, 0, 7); g.fill();
  }
}
