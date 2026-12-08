// Robot state machine: Patrol → Investigate → Chase → Search → Patrol.
// Sight cone + hearing. A* on the factory grid. Speed by hour (absent 1–2 AM, normal 2 AM, faster 3 AM).
import * as THREE from 'three';
import { nodeAt, astar, pathWorld } from '../world/nav.js';
import { heightAt } from '../world/factoryLayout.js';

export const SPEED = { patrol: 1.55, patrol3: 2.35, investigate: 1.9, chase: 3.15, search: 1.3 };

export class RobotAI {
  constructor(robot, nav, director) {
    this.bot = robot; this.nav = nav; this.director = director;
    this.state = 'absent'; this.path = []; this.pi = 0; this.timer = 0; this.lastSeen = new THREE.Vector3();
    this.heard = null; this.hour = 1; this._ray = new THREE.Raycaster();
  }
  setHour(h) { this.hour = h; } // 1, 2, 3, ...
  hear(pos, strength = 1) { // called for footsteps, pipe bursts, fix ticks
    const d = Math.hypot(pos.x - this.bot.pos.x, pos.z - this.bot.pos.z);
    const range = 14 * strength;
    if (d < range && this.state !== 'absent' && this.state !== 'chase') {
      this.heard = pos.clone ? pos.clone() : new THREE.Vector3(pos.x, pos.y || 0, pos.z);
    }
  }
  canSee(player, occluders, flashlightOn) {
    const to = new THREE.Vector3(player.pos.x, player.eyeY || 1.6, player.pos.z).sub(this.bot.chest);
    const dist = to.length(); if (dist > (flashlightOn ? 22 : 14)) return false;
    const fwd = new THREE.Vector3(-Math.sin(this.bot.yaw), 0, -Math.cos(this.bot.yaw));
    to.y = 0; const flat = to.clone().normalize();
    if (fwd.dot(flat) < Math.cos(THREE.MathUtils.degToRad(48))) return false;
    this._ray.set(this.bot.chest, new THREE.Vector3(player.pos.x, player.eyeY || 1.6, player.pos.z).sub(this.bot.chest).normalize());
    this._ray.far = dist - 0.3;
    const hits = this._ray.intersectObjects(occluders, true);
    return hits.length === 0;
  }
  goTo(x, z) {
    const a = nodeAt(this.nav, this.bot.pos.x, this.bot.pos.z), b = nodeAt(this.nav, x, z);
    this.path = pathWorld(this.nav, astar(this.nav, a, b)); this.pi = 0;
  }
  _follow(dt) {
    if (!this.path.length || this.pi >= this.path.length) { this.bot.desiredSpeed = 0; return true; }
    const t = this.path[this.pi];
    const dx = t.x - this.bot.pos.x, dz = t.z - this.bot.pos.z, d = Math.hypot(dx, dz);
    if (d < 0.7) { this.pi++; return false; }
    const want = Math.atan2(-dx, -dz);
    let turn = want - this.bot.yaw; while (turn > Math.PI) turn -= Math.PI * 2; while (turn < -Math.PI) turn += Math.PI * 2;
    this.bot.yaw += Math.max(-3.2 * dt, Math.min(3.2 * dt, turn));
    return false;
  }
  spawn(x, z, yaw) { this.bot.place(x, z, yaw); this.bot.show(); this.state = 'patrol'; this.bot.state = 'patrol'; this.bot.play('roar', 0.05); this.timer = 2.2; }
  despawn() { this.bot.hide(); this.state = 'absent'; this.bot.state = 'absent'; this.path = []; }

  update(dt, player, occluders, flashlightOn) {
    if (!this.bot.ready) return 'absent';
    if (this.state === 'absent') { this.bot.desiredSpeed = 0; return 'absent'; }

    const see = this.hunt || this.canSee(player, occluders, flashlightOn);
    if (see) { this.lastSeen.set(player.pos.x, 0, player.pos.z); if (this.state !== 'chase') { this.state = 'chase'; this.bot.play('run', 0.15); this.goTo(player.pos.x, player.pos.z); this.repath = 0; } }

    const patrolSp = this.hour >= 3 ? SPEED.patrol3 : SPEED.patrol;

    switch (this.state) {
      case 'patrol': {
        if (this.timer > 0) { this.timer -= dt; this.bot.desiredSpeed = 0; break; } // roar intro
        if (this.bot.clip === 'roar') this.bot.play('walk');
        if (this.heard) { this.state = 'investigate'; this.bot.play('walk'); this.goTo(this.heard.x, this.heard.z); this.heard = null; break; }
        const hint = this.director.hint;
        if ((!this.path.length || this.pi >= this.path.length) && hint >= 0) {
          const n = this.nav.nodes[hint]; this.goTo(n.x, n.z); this.bot.play('walk');
        }
        this._follow(dt);
        this.bot.desiredSpeed = (this.path.length && this.pi < this.path.length) ? patrolSp : 0;
        if (this.clipNeed('walk') && this.bot.desiredSpeed > 0) this.bot.play('walk');
        break;
      }
      case 'investigate': {
        const done = this._follow(dt); this.bot.desiredSpeed = SPEED.investigate;
        if (this.heard) { this.goTo(this.heard.x, this.heard.z); this.heard = null; }
        if (done) { this.state = 'search'; this.timer = 4 + Math.random() * 3; this.bot.play('idle'); this.bot.desiredSpeed = 0; }
        break;
      }
      case 'chase': {
        this.repath = (this.repath || 0) - dt;
        if (this.repath <= 0) { this.goTo(this.lastSeen.x, this.lastSeen.z); this.repath = 0.45; }
        this._follow(dt); this.bot.desiredSpeed = this.hunt ? this.huntSpeed || 2.7 : SPEED.chase;
        if (this.clipNeed('run')) this.bot.play('run');
        if (!see) { this.lost = (this.lost || 0) + dt; if (this.lost > 2.4) { this.state = 'search'; this.timer = 5; this.bot.play('idle'); this.bot.desiredSpeed = 0; } }
        else this.lost = 0;
        // catch
        const d = Math.hypot(player.pos.x - this.bot.pos.x, player.pos.z - this.bot.pos.z);
        if (d < 1.85 && Math.abs((player.eyeY || 1.65) - (this.bot.pos.y + 1.6)) < 3) return 'catch';
        break;
      }
      case 'search': {
        this.timer -= dt; this.bot.desiredSpeed = 0;
        this.bot.yaw += Math.sin(this.timer * 1.3) * dt * 0.8;
        if (this.heard) { this.state = 'investigate'; this.goTo(this.heard.x, this.heard.z); this.heard = null; this.bot.play('walk'); break; }
        if (this.timer <= 0) { this.state = 'patrol'; this.bot.play('walk'); this.path = []; }
        break;
      }
    }
    this.bot.state = this.state;
    return this.state;
  }
  clipNeed(n) { return this.bot.clip !== n && this.bot.clip !== 'roar'; }
}
