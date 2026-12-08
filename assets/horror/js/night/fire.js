// 4 AM fires (original, fully procedural): GPU-animated billboard flames, rising smoke and embers — one draw call
// each, no per-frame CPU particle work. A few fires sit across routes, so the player has to go round them;
// standing close builds heat (orange screen edge, stamina drain) and the player is pushed back out of the flames.
import * as THREE from 'three';
import { loop } from '../core/audio.js';

export const FIRE_SPOTS = [
  { x: 50, z: 50.5, r: 2.1 },   // service corridor hall→boiler (blocks it: take the east corridor)
  { x: 66, z: 28.5, r: 2.8 },   // middle of the main hall, in front of the exit route
  { x: 36, z: 22, r: 2.3 },     // west hall under the mezzanine
  { x: 58, z: 66, r: 2.8 },     // boiler hall
  { x: 75, z: 41, r: 1.9 },     // east hall
  { x: 0, z: -100, r: 2.2 },    // spare slot: the 4 AM explosion lights one where it happens
];
const NOISE = `
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p){ float a = 0.5, s = 0.0; for (int i = 0; i < 4; i++) { s += a * vn(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }`;
// per-instance billboard: aC = centre (world), aS = (w, h), aD = (seed, fireIndex, kind)
const BB = `
attribute vec3 aC; attribute vec2 aS; attribute vec3 aD; uniform float uGrow[6]; uniform float uT;
varying vec2 vUv; varying float vSeed; varying float vA;
vec3 camRight(){ return vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]); }`;

export class Fires {
  constructor(scene) {
    this.scene = scene; this.t = 0; this.spots = FIRE_SPOTS.map(s => ({ ...s, grow: 0, target: 0 }));
    const grow = { value: new Array(6).fill(0) }, T = { value: 0 }; this.U = { uGrow: grow, uT: T };
    // ---- flames: 9 quads per fire
    const nF = 9, quad = new THREE.PlaneGeometry(1, 1); quad.translate(0, 0.5, 0);
    const fg = new THREE.InstancedBufferGeometry(); fg.index = quad.index; fg.attributes.position = quad.attributes.position; fg.attributes.uv = quad.attributes.uv;
    const C = [], S = [], D = []; let seed = 1; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
    this.spots.forEach((s, fi) => { for (let k = 0; k < nF; k++) { const a = rnd() * 6.283, rr = s.r * (k === 0 ? 0 : 0.25 + 0.55 * rnd());
      C.push(s.x + Math.cos(a) * rr, 0, s.z + Math.sin(a) * rr); const h = (k === 0 ? 3.2 : 1.3 + rnd() * 1.7) * (s.r / 2.4) * 1.5; S.push(h * 0.75, h); D.push(rnd() * 50, fi, 0); } });
    fg.setAttribute('aC', new THREE.InstancedBufferAttribute(new Float32Array(C), 3)); fg.setAttribute('aS', new THREE.InstancedBufferAttribute(new Float32Array(S), 2));
    fg.setAttribute('aD', new THREE.InstancedBufferAttribute(new Float32Array(D), 3)); fg.instanceCount = C.length / 3;
    this.flameAttr = fg.attributes.aC;
    const flameMat = new THREE.ShaderMaterial({ uniforms: this.U, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
      vertexShader: BB + `void main(){ float g = uGrow[int(aD.y)]; vec2 sz = aS * g * (0.9 + 0.1 * sin(uT * 3.0 + aD.x));
        vec3 p = aC + camRight() * position.x * sz.x + vec3(0.0, 1.0, 0.0) * position.y * sz.y; vUv = uv; vSeed = aD.x; vA = g;
        gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0); }`,
      fragmentShader: NOISE + `uniform float uT; varying vec2 vUv; varying float vSeed; varying float vA;
        void main(){ vec2 uv = vUv; float n = fbm(vec2(uv.x * 3.2 + vSeed, uv.y * 2.4 - uT * 2.6 - vSeed));
          float n2 = fbm(vec2(uv.x * 7.0 - vSeed, uv.y * 5.0 - uT * 4.1));
          float cx = abs(uv.x - 0.5) * 2.0; float w = 0.95 - uv.y * 0.75;
          float f = (1.0 - smoothstep(w * 0.5, w, cx + (n - 0.5) * 0.55)) * (1.0 - smoothstep(0.35, 1.0, uv.y + (n2 - 0.5) * 0.35));
          f *= smoothstep(0.0, 0.08, uv.y); f = clamp(f * (0.7 + n * 0.8), 0.0, 1.0);
          vec3 col = mix(vec3(0.45, 0.03, 0.0), vec3(1.0, 0.3, 0.02), smoothstep(0.05, 0.42, f)); col = mix(col, vec3(1.0, 0.62, 0.16), smoothstep(0.5, 0.85, f)); col = mix(col, vec3(1.0, 0.9, 0.65), smoothstep(0.92, 1.0, f));
          float a = smoothstep(0.03, 0.4, f) * vA; if (a < 0.004) discard; gl_FragColor = vec4(col * a * 1.25, a * 0.85); }` });
    this.flames = new THREE.Mesh(fg, flameMat); this.flames.frustumCulled = false; this.flames.renderOrder = 5; scene.add(this.flames);
    // ---- smoke: 16 quads per fire, rising/expanding in the shader
    const nS = 16, sg = new THREE.InstancedBufferGeometry(); const sq = new THREE.PlaneGeometry(1, 1); sg.index = sq.index; sg.attributes.position = sq.attributes.position; sg.attributes.uv = sq.attributes.uv;
    const C2 = [], S2 = [], D2 = [];
    this.spots.forEach((s, fi) => { for (let k = 0; k < nS; k++) { C2.push(s.x + (rnd() - 0.5) * s.r, 1.2, s.z + (rnd() - 0.5) * s.r); S2.push(k / nS, 0.6 + rnd() * 0.5); D2.push(rnd() * 50, fi, 1); } });
    sg.setAttribute('aC', new THREE.InstancedBufferAttribute(new Float32Array(C2), 3)); sg.setAttribute('aS', new THREE.InstancedBufferAttribute(new Float32Array(S2), 2));
    sg.setAttribute('aD', new THREE.InstancedBufferAttribute(new Float32Array(D2), 3)); sg.instanceCount = C2.length / 3; this.smokeAttr = sg.attributes.aC;
    const smokeMat = new THREE.ShaderMaterial({ uniforms: this.U, transparent: true, depthWrite: false, fog: false,
      vertexShader: BB + `varying float vAge; void main(){ float g = uGrow[int(aD.y)]; float age = fract(uT * 0.07 * aS.y + aS.x); vAge = age;
        vec3 c = aC + vec3(sin(aD.x + uT * 0.3) * age * 2.0, age * 9.0 * g, cos(aD.x * 1.3 + uT * 0.25) * age * 2.0);
        float sz = (1.4 + age * 5.0) * g; vec3 up = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]);
        float r = aD.x + uT * 0.1; vec2 q = mat2(cos(r), -sin(r), sin(r), cos(r)) * position.xy;
        vec3 p = c + camRight() * q.x * sz + up * q.y * sz; vUv = uv; vSeed = aD.x; vA = g; gl_Position = projectionMatrix * viewMatrix * vec4(p, 1.0); }`,
      fragmentShader: NOISE + `uniform float uT; varying vec2 vUv; varying float vSeed; varying float vA; varying float vAge;
        void main(){ vec2 d = vUv - 0.5; float r = length(d) * 2.0; float n = fbm(vUv * 3.0 + vSeed + uT * 0.05);
          float a = (1.0 - smoothstep(0.3, 1.0, r + (n - 0.5) * 0.6)) * smoothstep(0.0, 0.15, vAge) * (1.0 - smoothstep(0.55, 1.0, vAge)) * 0.42 * vA;
          vec3 col = mix(vec3(0.35, 0.12, 0.03), vec3(0.025, 0.024, 0.026), smoothstep(0.0, 0.25, vAge)); if (a < 0.003) discard; gl_FragColor = vec4(col, a); }` });
    this.smoke = new THREE.Mesh(sg, smokeMat); this.smoke.frustumCulled = false; this.smoke.renderOrder = 6; scene.add(this.smoke);
    // ---- embers: points rising and swirling
    const nE = 60, pos = [], ed = [];
    this.spots.forEach((s, fi) => { for (let k = 0; k < nE; k++) { pos.push(s.x + (rnd() - 0.5) * s.r * 1.4, 0.3, s.z + (rnd() - 0.5) * s.r * 1.4); ed.push(rnd(), rnd() * 50, fi); } });
    const eg = new THREE.BufferGeometry(); eg.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); eg.setAttribute('aD', new THREE.Float32BufferAttribute(ed, 3));
    this.emberAttr = eg.attributes.position;
    const emberMat = new THREE.ShaderMaterial({ uniforms: this.U, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      vertexShader: `attribute vec3 aD; uniform float uGrow[6]; uniform float uT; varying float vA;
        void main(){ float g = uGrow[int(aD.z)]; float age = fract(uT * (0.18 + aD.x * 0.2) + aD.x);
          vec3 p = position + vec3(sin(uT * 1.7 + aD.y) * age * 1.6, age * 8.0, cos(uT * 1.3 + aD.y * 1.7) * age * 1.6);
          vA = g * (1.0 - age) * (0.6 + 0.4 * sin(uT * 13.0 + aD.y * 9.0)); vec4 mv = viewMatrix * vec4(p, 1.0); gl_Position = projectionMatrix * mv;
          gl_PointSize = clamp(22.0 / -mv.z, 1.0, 6.0) * g; }`,
      fragmentShader: `varying float vA; void main(){ float r = length(gl_PointCoord - 0.5) * 2.0; float a = (1.0 - r) * vA; if (a < 0.01) discard; gl_FragColor = vec4(vec3(1.0, 0.5, 0.12) * a * 3.0, a); }` });
    this.embers = new THREE.Points(eg, emberMat); this.embers.frustumCulled = false; scene.add(this.embers);
    // ---- floor glow + scorch under each fire
    const gc = document.createElement('canvas'); gc.width = gc.height = 128; const g2 = gc.getContext('2d'), gr = g2.createRadialGradient(64, 64, 0, 64, 64, 64);
    gr.addColorStop(0, 'rgba(255,140,40,1)'); gr.addColorStop(0.35, 'rgba(255,90,20,0.5)'); gr.addColorStop(1, 'rgba(120,20,0,0)'); g2.fillStyle = gr; g2.fillRect(0, 0, 128, 128);
    const glowTex = new THREE.CanvasTexture(gc);
    this.glows = this.spots.map(s => { const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: glowTex, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, opacity: 0 }));
      m.rotation.x = -Math.PI / 2; m.position.set(s.x, 0.03, s.z); m.scale.setScalar(s.r * 4.2); scene.add(m); return m; });
    // ---- two shared flickering lights follow the two fires nearest the player (created now so shaders don't recompile at 4 AM)
    this.lights = [0, 1].map(() => { const l = new THREE.PointLight(0xff7a2a, 0, 30, 1.5); l.position.set(0, -50, 0); scene.add(l); return l; });
    this.snd = []; this.active = false;
  }
  setSpot(i, x, z, r) { const s = this.spots[i]; s.x = x; s.z = z; s.r = r ?? s.r;
    for (const [attr, per] of [[this.flameAttr, 9], [this.smokeAttr, 16], [this.emberAttr, 60]]) {
      for (let k = 0; k < per; k++) { const j = i * per + k, a = k * 2.4, rr = per === 9 ? (k ? s.r * 0.5 : 0) : s.r * 0.6 * ((k * 0.37) % 1); attr.setXYZ(j, x + Math.cos(a) * rr, attr.getY(j), z + Math.sin(a) * rr); }
      attr.needsUpdate = true; }
    this.glows[i].position.set(x, 0.03, z); }
  ignite(i, t = 1) { const s = this.spots[i]; s.target = 1; s.growRate = 1 / t; this.active = true;
    if (!s.snd) { const o = new THREE.Object3D(); o.position.set(s.x, 1, s.z); this.scene.add(o); s.snd = loop('fire', 0.9, o, { max: 16, ref: 2.5 }); s.anchor = o; } }
  igniteAll() { for (let i = 0; i < 5; i++) setTimeout(() => this.ignite(i, 2.5), i * 450); }
  // returns heat 0..1 at the player and pushes the player out of the flames
  update(dt, player) {
    this.t += dt; this.U.uT.value = this.t; let heat = 0;
    this.spots.forEach((s, i) => { s.grow += (s.target - s.grow) * Math.min(1, dt * (s.growRate || 1)); this.U.uGrow.value[i] = s.grow; this.glows[i].material.opacity = s.grow * (0.55 + 0.1 * Math.sin(this.t * 11 + i));
      if (s.snd && s.snd.setVolume) s.snd.setVolume(0.9 * s.grow);
      if (s.grow < 0.2 || !player) return;
      const dx = player.pos.x - s.x, dz = player.pos.z - s.z, d = Math.hypot(dx, dz), R = s.r * s.grow + 0.35;
      if (d < R && d > 1e-4) { player.pos.x = s.x + dx / d * R; player.pos.z = s.z + dz / d * R; }
      heat = Math.max(heat, Math.min(1, Math.max(0, 1 - (d - s.r) / 3.0)) * s.grow); });
    if (player && this.active) {
      const order = this.spots.map((s, i) => [s.grow > 0.05 ? (player.pos.x - s.x) ** 2 + (player.pos.z - s.z) ** 2 : 1e9, i]).sort((a, b) => a[0] - b[0]);
      this.lights.forEach((l, k) => { const s = this.spots[order[k][1]]; if (order[k][0] > 1e8) { l.intensity = 0; return; }
        l.position.set(s.x + Math.sin(this.t * 7 + k) * 0.2, 1.6 + s.r * 0.3, s.z + Math.cos(this.t * 5.3 + k) * 0.2);
        l.intensity = s.grow * s.r * 38 * (0.8 + 0.12 * Math.sin(this.t * 17 + k) + 0.08 * Math.sin(this.t * 31.7)); });
    }
    return heat;
  }
}
