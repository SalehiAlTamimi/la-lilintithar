// Original jumpscare: a short dead silence, then the face LUNGES at the camera (zoom blur, fov punch), harsh red
// under-light and a dying, strobing torch so the face is never statically lit, a scream with a sub-thump, trauma
// shake, then a fade to black and gameResult('lose'). No copied audio or visuals, no gore.
import * as THREE from 'three';
import { oneShot, audio } from '../core/audio.js';
import { gameResult } from '../core/bridge.js';

export class Jumpscare {
  constructor(renderer, scene, cam, robot) {
    this.renderer = renderer; this.scene = scene; this.cam = cam; this.robot = robot;
    this.active = false; this.t = 0; this.phase = 'off'; this.post = null; this.fl = null;
    this.flash = document.createElement('div');
    Object.assign(this.flash.style, { position: 'fixed', inset: '0', zIndex: 80, pointerEvents: 'none', background: '#000', opacity: '0' });
    document.body.appendChild(this.flash);
    this.shake = new THREE.Vector3(); this.trauma = 0;
    // all lights exist from the start at intensity 0 so the light count never changes (no shader recompiles)
    this.faceLight = new THREE.PointLight(0xdfe8ff, 0, 4, 1.6); scene.add(this.faceLight);     // the dying torch
    this.underLight = new THREE.PointLight(0xff2a14, 0, 3, 1.5); scene.add(this.underLight);   // harsh red from below
    this.rimLight = new THREE.PointLight(0xa8c0ff, 0, 4, 1.4); scene.add(this.rimLight);       // cold rim from behind
    this.head = new THREE.Vector3(); this.fwd = new THREE.Vector3(); this.right = new THREE.Vector3(); this.look = new THREE.Vector3();
    this.strobeT = 0; this.strobe = 1;
  }
  start(reachedTime) {
    if (this.active) return; this.active = true; this.reachedTime = reachedTime;
    this.phase = 'silence'; this.t = 0;
    try { audio.sources.forEach(s => { if (s.isPlaying && s.getVolume) s.setVolume(Math.min(s.getVolume(), 0.02)); }); } catch (e) {}
    if (this.fl) this.fl.extFlicker = 1;
  }
  update(dt, clockText) {
    if (this.frozen) return; // debug/screenshot only
    if (!this.active) {
      if (this.trauma > 0) { this.trauma = Math.max(0, this.trauma - dt * 2); this._applyShake(); }
      return;
    }
    this.t += dt;
    const P = this.post;
    if (this.phase !== 'silence' && this.robot._unnatural) { this.robot._unnatural(dt); this.robot._updateEyeGlow && this.robot._updateEyeGlow(); }
    if (this.phase === 'silence') {
      // the torch dies in the silence: stutters, goes out
      if (this.fl) this.fl.extFlicker = this.t < 0.45 ? (Math.random() < 0.5 ? 0.1 : 1) : 0;
      this.flash.style.opacity = '0';
      if (this.t >= 0.7) { this.phase = 'lunge'; this.t = 0; this._cutToFace(); oneShot('scream', 1.0); oneShot('thump', 1.0); this.trauma = 1; }
    } else if (this.phase === 'lunge') {
      const k = Math.min(1, this.t / 0.2), e = k * k * (3 - 2 * k);
      const dist = 1.75 + (0.4 - 1.75) * e;                       // the face rushes in from 1.75 m to 0.5 m
      this._frame(dist, 62 - 16 * e);
      if (P) P.blur = 1.0 * (1 - e) + 0.35;
      this.flash.style.background = '#ff2a18'; this.flash.style.opacity = String(k < 0.25 ? 0.35 : 0);
      this._lights(dt, 1.0);
      if (this.t >= 0.2) { this.phase = 'hold'; this.t = 0; }
    } else if (this.phase === 'hold') {
      this.flash.style.opacity = '0';
      this._frame(0.4 - 0.05 * Math.min(1, this.t / 1.0), 46 + Math.sin(this.t * 31) * 0.6);   // keeps creeping closer
      if (P) P.blur = 0.3 * Math.exp(-this.t * 6) + (Math.random() < 0.05 ? 0.25 : 0);
      this.trauma = 0.75 * Math.exp(-this.t * 1.4);
      this._lights(dt, 1.0);
      if (this.t >= 1.0) { this.phase = 'fade'; this.t = 0; }
    } else if (this.phase === 'fade') {
      this.flash.style.background = '#000'; this.flash.style.opacity = String(Math.min(1, this.t / 0.55));
      this.trauma = 0.25 * Math.exp(-this.t * 2);
      this._lights(dt, 1 - Math.min(1, this.t / 0.5));
      if (P) P.blur = 0;
      if (this.t >= 0.7) { this.phase = 'done'; if (P) P.blur = 0; gameResult('lose', this.reachedTime || clockText()); }
    }
    this._applyShake();
  }
  // flickering, never-static face lighting
  _lights(dt, amt) {
    this.strobeT -= dt;
    if (this.strobeT <= 0) { this.strobe = Math.random() < 0.3 ? 0.05 : 0.5 + Math.random() * 0.8; this.strobeT = 0.03 + Math.random() * 0.09; }
    const fl = Math.random();
    this.faceLight.intensity = 2.4 * this.strobe * amt;
    this.underLight.intensity = (0.5 + 0.7 * fl) * amt;
    this.rimLight.intensity = 10 * amt;
  }
  _frame(dist, fov) {
    const r = this.robot;
    if (r.headWorld) r.headWorld(this.head);
    const pos = this.head.clone().addScaledVector(this.fwd, dist); pos.y += 0.02;
    this.cam.position.copy(pos);
    this.cam.lookAt(this.look.copy(this.head).add(new THREE.Vector3(0, -0.02, 0)));
    this.cam.fov = fov; this.cam.updateProjectionMatrix();
    const toCam = this.fwd;
    this.faceLight.position.copy(this.head).addScaledVector(toCam, 0.32).addScaledVector(this.right, 0.10).add(new THREE.Vector3(0, -0.32, 0)); // the dropped torch, from below
    this.underLight.position.copy(this.head).addScaledVector(toCam, 0.25).add(new THREE.Vector3(0, -0.38, 0)).addScaledVector(this.right, -0.05);
    this.rimLight.position.copy(this.head).addScaledVector(toCam, -0.4).add(new THREE.Vector3(0, 0.25, 0)).addScaledVector(this.right, 0.3);
  }
  _cutToFace() {
    const r = this.robot;
    this.fwd.set(-Math.sin(r.yaw), 0, -Math.cos(r.yaw));
    this.right.set(-this.fwd.z, 0, this.fwd.x);
    const vm = this.scene.getObjectByName('viewModel'); if (vm) vm.visible = false;
    if (this.fl) this.fl.extFlicker = 0;
    r.play && r.play('roar', 0.02);
    this._frame(1.75, 62);
  }
  _applyShake() {
    if (this.trauma <= 0.001) return;
    const a = this.trauma * this.trauma * 0.08;
    this.cam.position.x += (Math.random() - 0.5) * a;
    this.cam.position.y += (Math.random() - 0.5) * a * 0.7;
    this.cam.rotation.z += (Math.random() - 0.5) * a * 0.4;
  }
}
