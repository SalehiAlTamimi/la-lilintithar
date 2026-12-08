// Breakable pipes. M1 builds ONE (south corridor). Data-driven so M2+ just adds entries.
// Break → burst + looping hiss (positional, linear roll-off to 0 at 12 m → only audible nearby),
// steam plume particles lit by the flashlight (and by night-vision on CCTV), joint knocked askew.
// Fix → hold for PIPE_FIX_SECONDS within reach; the valve wheel turns with progress.
import * as THREE from 'three';
import { PIPE_FIX_SECONDS } from '../config.js';
import { loop, oneShot, whenAudio } from '../core/audio.js';

export const PIPE_DEFS = [
  { id: 'P1', name: 'أنبوب الجدار الجنوبي', x: 34, y: 1.15, z: 47.6, rotY: 0, nz: -1, camera: 2, reach: 2.4 },
  { id: 'P2', name: 'أنبوب الجنوب الشرقي', x: 64, y: 1.15, z: 47.6, rotY: 0, nz: -1, camera: 2, reach: 2.4 },
  { id: 'P3', name: 'أنبوب الجدار الغربي', x: 20.4, y: 1.15, z: 30, rotY: Math.PI / 2, nz: 1, camera: 0, reach: 2.4 },
  { id: 'P4', name: 'أنبوب باب الخروج', x: 83.6, y: 1.15, z: 38, rotY: -Math.PI / 2, nz: 1, camera: 0, reach: 2.4 },
  { id: 'P5', name: 'أنبوب صالة الغلايات', x: 56, y: 1.15, z: 75.6, rotY: 0, nz: -1, camera: 3, reach: 2.4 },
  { id: 'P6', name: 'أنبوب المقصف', x: 4.4, y: 1.15, z: 28, rotY: Math.PI / 2, nz: 1, camera: 1, reach: 2.4 },
];

const steamU = { uFlPos: { value: new THREE.Vector3() }, uFlDir: { value: new THREE.Vector3() }, uOn: { value: 1 }, uNV: { value: 0 } };
export const steamUniforms = steamU;

class Pipe {
  constructor(def, scene) {
    this.def = def; this.nz = def.nz ?? 1; this.broken = false; this.progress = 0; this.brokenAt = -1;
    const g = this.group = new THREE.Group(); g.position.set(def.x, def.y, def.z); if (def.rotY) g.rotation.y = def.rotY; scene.add(g);
    const rust = new THREE.MeshStandardMaterial({ color: 0x7a4a33, roughness: 0.75, metalness: 0.6 });
    const steel = new THREE.MeshStandardMaterial({ color: 0x55595d, roughness: 0.4, metalness: 0.85 });
    const red = new THREE.MeshStandardMaterial({ color: 0x8a1a12, roughness: 0.5, metalness: 0.4 });
    // joint: two flanges + bolts + short spool that tilts when broken
    this.spool = new THREE.Group(); g.add(this.spool);
    const sp = new THREE.Mesh(new THREE.CylinderGeometry(0.17, 0.17, 0.9, 16), rust); sp.rotation.z = Math.PI / 2; this.spool.add(sp);
    for (const sx of [-0.45, 0.45]) {
      const f = new THREE.Mesh(new THREE.CylinderGeometry(0.27, 0.27, 0.07, 16), steel); f.rotation.z = Math.PI / 2; f.position.x = sx; g.add(f);
      for (let k = 0; k < 6; k++) { const b = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.022, 0.12, 6), steel); b.rotation.z = Math.PI / 2; const a = k / 6 * Math.PI * 2; b.position.set(sx, Math.cos(a) * 0.22, Math.sin(a) * 0.22); g.add(b); }
    }
    // valve wheel on top
    this.wheel = new THREE.Group(); this.wheel.position.set(0, 0.42, 0.0); g.add(this.wheel);
    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.3, 8), steel); stem.position.y = -0.15; g.add(stem); stem.position.y = 0.27;
    const ring = new THREE.Mesh(new THREE.TorusGeometry(0.2, 0.025, 8, 24), red); ring.rotation.x = Math.PI / 2; this.wheel.add(ring);
    for (let k = 0; k < 3; k++) { const sk = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.02, 0.025), red); sk.rotation.y = k * Math.PI / 3; this.wheel.add(sk); }
    g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
    // warning lamp (blinks when broken — readable on CCTV)
    this.lampMat = new THREE.MeshBasicMaterial({ color: 0x220000 });
    const lamp = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 8), this.lampMat); lamp.position.set(0.6, 0.35, 0.05 * this.nz); g.add(lamp);
    // steam particles
    const N = this.N = 160; this.p = new Float32Array(N * 3); this.v = new Float32Array(N * 3); this.life = new Float32Array(N); this.size = new Float32Array(N);
    for (let i = 0; i < N; i++) this.life[i] = -1;
    const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.BufferAttribute(this.p, 3)); geo.setAttribute('life', new THREE.BufferAttribute(this.life, 1)); geo.setAttribute('size', new THREE.BufferAttribute(this.size, 1));
    this.geo = geo;
    const mat = new THREE.ShaderMaterial({
      uniforms: steamU, transparent: true, depthWrite: false,
      vertexShader: `attribute float life; attribute float size; uniform vec3 uFlPos; uniform vec3 uFlDir; uniform float uOn; uniform float uNV; varying float vA; varying float vL;
        void main(){ vec4 wp=modelMatrix*vec4(position,1.); vec3 d=wp.xyz-uFlPos; float dist=length(d); float lit=smoothstep(0.82,0.97,dot(d/dist,uFlDir))*smoothstep(16.,2.,dist)*uOn;
          vL=0.10+1.3*lit+uNV*0.9; vA=life<0.?0.:smoothstep(0.,0.15,life)*smoothstep(1.,0.35,life);
          vec4 mv=viewMatrix*wp; gl_Position=projectionMatrix*mv; gl_PointSize=life<0.?0.:size*(260./-mv.z); }`,
      fragmentShader: `varying float vA; varying float vL; void main(){ vec2 q=gl_PointCoord-0.5; float a=smoothstep(0.5,0.05,length(q))*vA*0.32; gl_FragColor=vec4(vec3(0.82,0.85,0.88)*vL,a); }`,
    });
    this.points = new THREE.Points(geo, mat); this.points.frustumCulled = false; g.add(this.points);
    this.emit = 0; this.t = 0;
    whenAudio(() => { this.hiss = loop('steam', def.vent ? 0.35 : 0, g, { max: def.vent ? 8 : 12, ref: 1.2 }); });
    if (def.vent) { this.spool.visible = false; this.wheel.visible = false; g.children.forEach(o => { if (o !== this.points) o.visible = false; }); }
  }
  break(now) {
    if (this.broken) return; this.broken = true; this.progress = 0; this.brokenAt = now;
    this.spool.rotation.set(0.12, 0, 0.09); this.spool.position.set(0, -0.04, 0.03);
    oneShot('burst', 1.0, this.group, 1, 16);
    if (this.hiss) this.hiss.setVolume(1.0);
  }
  fix() {
    this.broken = false; this.progress = 0; this.spool.rotation.set(0, 0, 0); this.spool.position.set(0, 0, 0);
    if (this.hiss) this.hiss.setVolume(0); oneShot('clunk', 0.9, this.group);
  }
  update(dt) {
    this.t += dt;
    this.lampMat.color.setHex(this.broken && Math.sin(this.t * 8) > 0 ? 0xff2010 : 0x220000);
    if (this.broken || this.def.vent) { this.emit += dt * (this.def.vent ? 22 : 70); if (this.hiss) this.hiss.setPlaybackRate(0.92 + 0.12 * Math.sin(this.t * 3.1)); }
    for (let i = 0; i < this.N; i++) {
      if (this.life[i] < 0) { if (this.emit >= 1) { this.emit -= 1; this.life[i] = 0; this.p[i * 3] = (Math.random() - 0.5) * 0.15; this.p[i * 3 + 1] = 0.05; this.p[i * 3 + 2] = 0.12 * this.nz;
        this.v[i * 3] = (Math.random() - 0.5) * 0.8; this.v[i * 3 + 1] = 0.6 + Math.random() * 0.9; this.v[i * 3 + 2] = (1.6 + Math.random() * 1.4) * this.nz; this.size[i] = 0.12; } continue; }
      this.life[i] += dt / 1.8; if (this.life[i] > 1) { this.life[i] = -1; continue; }
      this.v[i * 3 + 2] *= 1 - dt * 1.6; this.v[i * 3] *= 1 - dt * 0.5; this.v[i * 3 + 1] += dt * 0.35;
      this.p[i * 3] += this.v[i * 3] * dt; this.p[i * 3 + 1] += this.v[i * 3 + 1] * dt; this.p[i * 3 + 2] += this.v[i * 3 + 2] * dt;
      this.size[i] = 0.12 + this.life[i] * 1.1;
    }
    this.geo.attributes.position.needsUpdate = this.geo.attributes.life.needsUpdate = this.geo.attributes.size.needsUpdate = true;
  }
  worldPos(v = new THREE.Vector3()) { return v.set(this.def.x, this.def.y, this.def.z); }
}

// Decorative, always-on steam vents (not breakable, not part of the lose rule).
export const VENT_DEFS = [ { vent: true, x: 81.5, y: 0.25, z: 46.8, nz: -1 }, { vent: true, x: 46, y: 9.3, z: 75.3, nz: -1 }, { vent: true, x: 21, y: 6, z: 46.5, nz: 1 } ];

export class PipeSystem {
  constructor(scene) { this.vents = VENT_DEFS.map(d => new Pipe(d, scene)); this.list = PIPE_DEFS.map(d => new Pipe(d, scene)); this.holding = null; this.tickAcc = 0; this.onFixed = null; }
  get brokenCount() { return this.list.filter(p => p.broken).length; }
  nearestBroken(pos) {
    let best = null, bd = 1e9;
    for (const p of this.list) if (p.broken) { const d = Math.hypot(pos.x - p.def.x, pos.z - p.def.z) + Math.abs(pos.y - 1.65 - (p.def.y - 1.15)); if (d < bd) { bd = d; best = p; } }
    return best && bd <= best.def.reach ? best : null;
  }
  breakOne(now) { // break a random intact pipe; returns it
    const ok = this.list.filter(p => !p.broken); if (!ok.length) return null; const p = ok[Math.floor(Math.random() * ok.length)]; p.break(now); return p;
  }
  update(dt, pos, fixHeld) {
    const target = this.nearestBroken(pos);
    if (target && fixHeld) {
      target.progress += dt / PIPE_FIX_SECONDS; target.wheel.rotation.y += dt * 2.2; this.tickAcc += dt;
      if (this.tickAcc > 0.35) { this.tickAcc = 0; oneShot('tick', 0.5, target.group, 0.9 + Math.random() * 0.2); }
      if (target.progress >= 1) { target.fix(); this.onFixed && this.onFixed(target); }
    }
    this.list.forEach(p => p.update(dt)); this.vents.forEach(v => v.update(dt));
    return target;
  }
}
