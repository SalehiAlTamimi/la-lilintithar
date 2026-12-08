// First-person walker: circle-vs-segment/box collision, floor height (stairs), head bob,
// WALL-HUG speed (×HUG_MULT when within HUG_DISTANCE of a wall and moving parallel to it) and
// CORNER ASSIST (quick 90° eased turn when hugging a wall that ends at a corner and the stick turns that way,
// or when hugging into an inner corner and steering away). No running in M1 (unlocks 4 AM, M4).
import * as THREE from 'three';
import { EYE_HEIGHT, PLAYER_RADIUS, WALK_SPEED, HUG_DISTANCE, HUG_MULT, CORNER_TURN_TIME } from '../config.js';
import { heightAt } from '../world/factoryLayout.js';
import { oneShot } from '../core/audio.js';

export class Player {
  constructor(cam, segments, boxes) {
    this.cam = cam; this.segs = segments; this.boxes = boxes;
    // walls + edges of big props (conveyors, machines, crates) count for wall-hug / corner assist
    this.hugSegs = segments.concat(...boxes.filter(b => Math.max(b.maxX - b.minX, b.maxZ - b.minZ) > 1.1).map(b => [
      { ax: b.minX, az: b.minZ, bx: b.maxX, bz: b.minZ }, { ax: b.minX, az: b.maxZ, bx: b.maxX, bz: b.maxZ },
      { ax: b.minX, az: b.minZ, bx: b.minX, bz: b.maxZ }, { ax: b.maxX, az: b.minZ, bx: b.maxX, bz: b.maxZ }]));
    this.pos = new THREE.Vector3(10, 0, 12); this.yaw = 0; this.pitch = 0; this.eyeY = EYE_HEIGHT;
    this.vel = new THREE.Vector2(); this.hugK = 0; this.hug = null; this.hugTime = 0;
    this.turn = null; this.turnCooldown = 0; this.bob = 0; this.stepPhase = 0; this.baseFov = cam.fov;
    this.stats = { hugMult: 1, corners: 0, speed: 0 };
  }
  place(x, z, yaw) { this.pos.set(x, 0, z); this.yaw = yaw; this.pitch = 0; this.eyeY = heightAt(x, z) + EYE_HEIGHT; this.vel.set(0, 0); this.apply(0); }
  look(dx, dy) { if (this.turn) { this.turn.base -= dx; this.turn.target -= dx; } this.yaw -= dx; this.pitch = THREE.MathUtils.clamp(this.pitch - dy, -1.35, 1.35); }
  nearestWall(x, z) {
    let best = null, bd = 1e9;
    for (const s of this.hugSegs) {
      const dx = s.bx - s.ax, dz = s.bz - s.az, L2 = dx * dx + dz * dz; let t = ((x - s.ax) * dx + (z - s.az) * dz) / L2; const tc = Math.max(0, Math.min(1, t));
      const px = s.ax + dx * tc, pz = s.az + dz * tc, d = Math.hypot(x - px, z - pz);
      if (d < bd) { bd = d; best = { s, d, t, px, pz, L: Math.sqrt(L2), dirx: dx / Math.sqrt(L2), dirz: dz / Math.sqrt(L2) }; }
    }
    return best;
  }
  rayDist(x, z, fx, fz, max = 3) { // 2D ray vs wall segments
    let best = max;
    for (const s of this.hugSegs) {
      const ex = s.bx - s.ax, ez = s.bz - s.az, den = fx * ez - fz * ex; if (Math.abs(den) < 1e-6) continue;
      const t = ((s.ax - x) * ez - (s.az - z) * ex) / den, u = ((s.ax - x) * fz - (s.az - z) * fx) / den;
      if (t > 0 && t < best && u >= 0 && u <= 1) best = t;
    }
    return best;
  }
  update(dt, move) { // move: {x: strafe -1..1 (right +), y: forward -1..1}
    const fx = -Math.sin(this.yaw), fz = -Math.cos(this.yaw), rx = -fz, rz = fx; // right = (cos yaw, -sin yaw)
    let mx = rx * move.x + fx * move.y, mz = rz * move.x + fz * move.y; const mag = Math.min(1, Math.hypot(mx, mz));
    if (mag > 1e-3) { const n = Math.hypot(mx, mz); mx /= n; mz /= n; }
    // --- wall hug detection
    const w = this.nearestWall(this.pos.x, this.pos.z);
    let hugging = false, side = 0;
    if (w && w.d < HUG_DISTANCE + PLAYER_RADIUS * 0.2 && mag > 0.3) {
      const par = Math.abs(mx * w.dirx + mz * w.dirz);
      if (par > 0.8 && w.t > -0.02 && w.t < 1.02) hugging = true;
      // which side of the view the wall is on (+1 right, -1 left)
      side = Math.sign((w.px - this.pos.x) * rx + (w.pz - this.pos.z) * rz);
    }
    this.hugTime = hugging ? this.hugTime + dt : Math.max(0, this.hugTime - dt * 3);
    this.hugK += ((hugging ? 1 : 0) - this.hugK) * (1 - Math.exp(-dt / 0.25));
    const mult = 1 + (HUG_MULT - 1) * this.hugK; this.stats.hugMult = mult;
    if (hugging) this.hug = { side, w, at: performance.now() };
    // --- corner assist
    this.turnCooldown -= dt;
    if (!this.turn && this.turnCooldown <= 0 && this.hug && performance.now() - this.hug.at < 350 && Math.abs(move.x) > 0.55) {
      const hw = this.hug.w, steer = Math.sign(move.x);
      // distance to the hugged wall's end in the direction of travel
      const along = (mx * hw.dirx + mz * hw.dirz) >= 0 ? 1 : -1;
      const tNow = ((this.pos.x - hw.s.ax) * hw.dirx + (this.pos.z - hw.s.az) * hw.dirz);
      const toEnd = along > 0 ? hw.L - tNow : tNow;
      const outer = steer === this.hug.side && toEnd < 0.9;                                   // wall ends → wrap round it
      const inner = steer === -this.hug.side && this.rayDist(this.pos.x, this.pos.z, fx, fz, 1.6) < 1.5; // wall ahead → turn away
      if (outer || inner) { this.turn = { base: this.yaw, target: this.yaw - steer * Math.PI / 2, t: 0 }; this.turnCooldown = 0.6; this.stats.corners++; this.stats.lastCorner = outer ? 'outer' : 'inner'; }
    }
    if (this.turn) {
      this.turn.t += dt / CORNER_TURN_TIME; const k = Math.min(1, this.turn.t), e = 1 - Math.pow(1 - k, 3);
      this.yaw = this.turn.base + (this.turn.target - this.turn.base) * e; if (k >= 1) this.turn = null;
    }
    // --- velocity (light smoothing keeps momentum through the corner turn)
    const sp = WALK_SPEED * mult * mag * (this.runMult || 1); const tvx = mx * sp, tvz = mz * sp;
    const a = 1 - Math.exp(-dt / (mag > 0.01 ? 0.12 : 0.08)); this.vel.x += (tvx - this.vel.x) * a; this.vel.y += (tvz - this.vel.y) * a;
    if (this.turn && mag > 0.1) { const s = this.vel.length(); this.vel.set(-Math.sin(this.yaw) * s * Math.max(0.3, move.y), -Math.cos(this.yaw) * s * Math.max(0.3, move.y)); }
    this.pos.x += this.vel.x * dt; this.pos.z += this.vel.y * dt; this.collide();
    this.stats.speed = this.vel.length();
    // --- height, bob, footsteps
    const floor = heightAt(this.pos.x, this.pos.z); this.eyeY += (floor + EYE_HEIGHT - this.eyeY) * (1 - Math.exp(-dt / 0.09));
    const spd = this.vel.length(); this.stepPhase += spd * dt / 0.78;
    if (this.stepPhase >= 1) { this.stepPhase -= 1; oneShot('step', 0.22 + Math.random() * 0.1, null, 0.85 + Math.random() * 0.3); if (this.onStep) this.onStep(this.pos); }
    this.bob += ((spd > 0.2 ? 1 : 0) - this.bob) * (1 - Math.exp(-dt / 0.2));
    this.apply(dt);
  }
  collide() {
    const R = PLAYER_RADIUS;
    for (let it = 0; it < 3; it++) {
      for (const s of this.segs) {
        const dx = s.bx - s.ax, dz = s.bz - s.az, L2 = dx * dx + dz * dz; const t = Math.max(0, Math.min(1, ((this.pos.x - s.ax) * dx + (this.pos.z - s.az) * dz) / L2));
        const px = s.ax + dx * t, pz = s.az + dz * t; let ox = this.pos.x - px, oz = this.pos.z - pz; const d = Math.hypot(ox, oz);
        const r = R + 0.15; if (d < r && d > 1e-6) { this.pos.x = px + ox / d * r; this.pos.z = pz + oz / d * r; }
      }
      for (const b of this.boxes) {
        const px = Math.max(b.minX, Math.min(b.maxX, this.pos.x)), pz = Math.max(b.minZ, Math.min(b.maxZ, this.pos.z));
        const ox = this.pos.x - px, oz = this.pos.z - pz, d = Math.hypot(ox, oz);
        if (d < R && d > 1e-6) { this.pos.x = px + ox / d * R; this.pos.z = pz + oz / d * R; }
        else if (d <= 1e-6) { this.pos.x = b.maxX + R; }
      }
    }
  }
  apply(dt) {
    const t = performance.now() / 1000, bobY = Math.sin(this.stepPhase * Math.PI * 2) * 0.03 * this.bob, bobX = Math.cos(this.stepPhase * Math.PI) * 0.015 * this.bob;
    this.cam.position.set(this.pos.x, this.eyeY + bobY + Math.sin(t * 0.9) * 0.004, this.pos.z);
    this.cam.rotation.set(this.pitch, this.yaw, bobX * 0.3, 'YXZ');
    const fov = this.baseFov + 4 * this.hugK; if (Math.abs(this.cam.fov - fov) > 0.01) { this.cam.fov = fov; this.cam.updateProjectionMatrix(); }
  }
}
