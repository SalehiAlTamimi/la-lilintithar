// Input: landscape touch (floating joystick on the left half, look-drag on the right half, contextual buttons)
// plus keyboard/mouse fallback for desktop tests (WASD/arrows, drag or pointer-lock to look, E hold = fix, C = cams, F = light).
import { LOOK_SENS } from '../config.js';

export class Input {
  constructor(root) {
    this.move = { x: 0, y: 0 }; this.lookDX = 0; this.lookDY = 0; this.fixHeld = false; this.keys = new Set();
    this.joy = null; this.lookId = null; this.onTap = null; this.onKey = null; this.enabled = true;
    this.base = document.getElementById('joyBase'); this.knob = document.getElementById('joyKnob');
    const opt = { passive: false };
    root.addEventListener('pointerdown', e => this.down(e), opt);
    window.addEventListener('pointermove', e => this.moveEv(e), opt);
    window.addEventListener('pointerup', e => this.up(e), opt); window.addEventListener('pointercancel', e => this.up(e), opt);
    window.addEventListener('keydown', e => { this.keys.add(e.code); if (e.code === 'KeyE') this.fixKey = true; this.onKey && this.onKey(e.code); });
    window.addEventListener('keyup', e => { this.keys.delete(e.code); if (e.code === 'KeyE') this.fixKey = false; });
    document.addEventListener('mousemove', e => { if (document.pointerLockElement) { this.addLook(e.movementX, e.movementY); } });
    root.addEventListener('contextmenu', e => e.preventDefault());
  }
  addLook(dx, dy) { const k = LOOK_SENS / Math.max(320, innerWidth); this.lookDX += dx * k; this.lookDY += dy * k; }
  down(e) {
    if (!this.enabled) return; e.preventDefault();
    const left = e.clientX < innerWidth * 0.5;
    if (e.pointerType !== 'mouse' && left && !this.joy) {
      this.joy = { id: e.pointerId, x: e.clientX, y: e.clientY };
      this.base.style.left = e.clientX + 'px'; this.base.style.top = e.clientY + 'px'; this.base.classList.add('on');
      this.knob.style.transform = 'translate(-50%,-50%)';
    } else if (this.lookId === null) {
      this.lookId = e.pointerId; this.lx = e.clientX; this.ly = e.clientY; this.downAt = performance.now(); this.sx = e.clientX; this.sy = e.clientY;
    }
  }
  moveEv(e) {
    if (this.joy && e.pointerId === this.joy.id) {
      const R = Math.min(70, innerHeight * 0.12); let dx = e.clientX - this.joy.x, dy = e.clientY - this.joy.y; const d = Math.hypot(dx, dy);
      if (d > R) { dx *= R / d; dy *= R / d; }
      const nx = dx / R, ny = dy / R, m = Math.hypot(nx, ny);
      if (m < 0.1) { this.joyVec = { x: 0, y: 0 }; } else { const k = (m - 0.1) / 0.9 / m; this.joyVec = { x: nx * k, y: -ny * k }; }
      this.knob.style.transform = `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px))`;
    } else if (e.pointerId === this.lookId) {
      this.addLook(e.clientX - this.lx, e.clientY - this.ly); this.lx = e.clientX; this.ly = e.clientY;
    }
  }
  up(e) {
    if (this.joy && e.pointerId === this.joy.id) { this.joy = null; this.joyVec = null; this.base.classList.remove('on'); }
    if (e.pointerId === this.lookId) {
      this.lookId = null;
      const moved = Math.hypot(e.clientX - this.sx, e.clientY - this.sy);
      if (moved < 12 && performance.now() - this.downAt < 350 && this.onTap) this.onTap(e.clientX, e.clientY);
    }
  }
  sample() {
    let x = 0, y = 0; const k = this.keys;
    if (k.has('KeyW') || k.has('ArrowUp')) y += 1; if (k.has('KeyS') || k.has('ArrowDown')) y -= 1;
    if (k.has('KeyD') || k.has('ArrowRight')) x += 1; if (k.has('KeyA') || k.has('ArrowLeft')) x -= 1;
    if (k.has('KeyQ')) this.lookDX -= 0.03; if (k.has('KeyR')) this.lookDX += 0.03;
    if (this.joyVec) { x = this.joyVec.x; y = this.joyVec.y; }
    this.move.x = x; this.move.y = y;
    const l = { dx: this.lookDX, dy: this.lookDY }; this.lookDX = this.lookDY = 0;
    return { move: this.move, look: l, fix: this.fixHeld || !!this.fixKey };
  }
}
