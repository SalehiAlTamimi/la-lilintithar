// Ending (original): a snowy pine forest at night outside the plant. Shamil's old car comes down the forest road
// with its headlights on, stops, he climbs out and waves; then the robot's last line and gameResult('win').
// Separate scene rendered straight to the canvas (ACES), so none of the factory's lights/post cost is paid here.
import * as THREE from 'three';
import { Human } from '../actors/human.js';
import { loop, oneShot } from '../core/audio.js';

let seed = 11; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const V = (x, y, z) => new THREE.Vector3(x, y, z);

function pineGeometry() {
  const parts = [], col = [];
  const add = (g, c, snowTop) => { g = g.toNonIndexed(); const n = g.attributes.normal, cs = [];
    for (let i = 0; i < n.count; i++) { const s = snowTop ? Math.max(0, n.getY(i)) : 0, k = Math.min(1, s * 1.6 + (snowTop ? 0.15 : 0)); const r = c[0] + (0.86 - c[0]) * k, gg = c[1] + (0.9 - c[1]) * k, b = c[2] + (0.97 - c[2]) * k; cs.push(r, gg, b); }
    g.setAttribute('color', new THREE.Float32BufferAttribute(cs, 3)); parts.push(g); };
  add(new THREE.CylinderGeometry(0.12, 0.18, 2.2, 6).translate(0, 1.1, 0), [0.16, 0.1, 0.06], false);
  const tiers = [[1.9, 2.6, 1.3], [1.5, 2.3, 2.6], [1.1, 2.0, 3.7], [0.7, 1.7, 4.7], [0.35, 1.2, 5.6]];
  for (const [r, h, y] of tiers) add(new THREE.ConeGeometry(r, h, 9, 1).translate(0, y + h / 2 - 0.3, 0), [0.05, 0.12, 0.08], true);
  const pos = [], nor = [], c = [];
  for (const g of parts) { pos.push(...g.attributes.position.array); nor.push(...g.attributes.normal.array); c.push(...g.attributes.color.array); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3));
  return g;
}
function snowGroundTex() {
  const N = 256, cv = document.createElement('canvas'); cv.width = cv.height = N; const g = cv.getContext('2d');
  g.fillStyle = '#c9d3e2'; g.fillRect(0, 0, N, N);
  for (let i = 0; i < 2500; i++) { const v = 190 + rnd() * 50; g.fillStyle = `rgba(${v},${v + 6},${v + 18},0.35)`; g.beginPath(); g.arc(rnd() * N, rnd() * N, 1 + rnd() * 5, 0, 7); g.fill(); }
  const t = new THREE.CanvasTexture(cv); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(30, 30); t.colorSpace = THREE.SRGBColorSpace; return t;
}
function roadTex() {
  const W = 128, H = 512, cv = document.createElement('canvas'); cv.width = W; cv.height = H; const g = cv.getContext('2d');
  const gr = g.createLinearGradient(0, 0, W, 0); gr.addColorStop(0, 'rgba(160,170,185,0)'); gr.addColorStop(0.2, 'rgba(150,160,176,0.8)'); gr.addColorStop(0.8, 'rgba(150,160,176,0.8)'); gr.addColorStop(1, 'rgba(160,170,185,0)');
  g.fillStyle = gr; g.fillRect(0, 0, W, H);
  for (const x of [0.3, 0.7]) { g.fillStyle = 'rgba(95,100,112,0.75)'; g.fillRect(W * x - 7, 0, 14, H); g.fillStyle = 'rgba(70,74,84,0.5)'; for (let y = 0; y < H; y += 6) g.fillRect(W * x - 5 + rnd() * 3, y, 8, 3); }
  const t = new THREE.CanvasTexture(cv); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(1, 20); t.colorSpace = THREE.SRGBColorSpace; return t;
}
function glowTex(r = 255, gC = 240, b = 210) {
  const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, `rgba(${r},${gC},${b},1)`); gr.addColorStop(0.2, `rgba(${r},${gC},${b},0.5)`); gr.addColorStop(1, `rgba(${r},${gC},${b},0)`); g.fillStyle = gr; g.fillRect(0, 0, 64, 64); return new THREE.CanvasTexture(c);
}
// a simple original boxy old 4x4 (no brand, no real model)
function buildCar() {
  const car = new THREE.Group();
  const paint = new THREE.MeshStandardMaterial({ color: 0x3f4a3a, roughness: 0.55, metalness: 0.35 });
  const dark = new THREE.MeshStandardMaterial({ color: 0x15171a, roughness: 0.8, metalness: 0.2 });
  const glass = new THREE.MeshStandardMaterial({ color: 0x0b0f14, roughness: 0.08, metalness: 0.9 });
  const chrome = new THREE.MeshStandardMaterial({ color: 0x9aa0a8, roughness: 0.25, metalness: 1 });
  const snow = new THREE.MeshStandardMaterial({ color: 0xe6edf6, roughness: 0.95 });
  const box = (m, w, h, d, x, y, z) => { const o = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m); o.position.set(x, y, z); o.castShadow = o.receiveShadow = true; car.add(o); return o; };
  box(paint, 1.78, 0.62, 3.9, 0, 0.78, 0);                 // body (front = -z)
  box(paint, 1.7, 0.66, 2.15, 0, 1.4, 0.45);               // cabin
  box(snow, 1.62, 0.07, 2.0, 0, 1.765, 0.45);              // snow on the roof
  box(glass, 1.64, 0.5, 0.04, 0, 1.42, -0.64).rotation.x = -0.22; // windscreen
  for (const s of [-1, 1]) box(glass, 0.04, 0.46, 1.8, s * 0.86, 1.42, 0.5);
  box(dark, 1.82, 0.22, 0.12, 0, 0.55, -1.98);              // bumper
  box(dark, 1.82, 0.22, 0.12, 0, 0.55, 1.98);
  box(chrome, 0.9, 0.26, 0.04, 0, 0.84, -1.96);             // grille
  for (const s of [-1, 1]) { box(paint, 0.3, 0.34, 3.6, s * 0.86, 0.95, 0).scale.set(0.5, 1, 1); }
  const wheelG = new THREE.CylinderGeometry(0.4, 0.4, 0.3, 18).rotateZ(Math.PI / 2), hubG = new THREE.CylinderGeometry(0.18, 0.18, 0.32, 10).rotateZ(Math.PI / 2);
  car.wheels = [];
  for (const [x, z] of [[-0.82, -1.25], [0.82, -1.25], [-0.82, 1.3], [0.82, 1.3]]) { const w = new THREE.Mesh(wheelG, dark); w.position.set(x, 0.4, z); w.castShadow = true; car.add(w); const h = new THREE.Mesh(hubG, chrome); w.add(h); car.wheels.push(w); }
  // driver door (left side, x -0.89) on a hinge at its front edge
  const hinge = new THREE.Group(); hinge.position.set(-0.9, 0, -0.4); car.add(hinge);
  const door = new THREE.Mesh(new THREE.BoxGeometry(0.06, 1.1, 1.05), paint); door.position.set(0, 1.08, 0.52); door.castShadow = true; hinge.add(door);
  const dg = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.42, 0.9), glass); dg.position.set(-0.01, 1.42, 0.52); hinge.add(dg); car.door = hinge;
  // headlights / taillights
  const lensM = new THREE.MeshBasicMaterial({ color: 0xfff4dc, toneMapped: false }), tailM = new THREE.MeshBasicMaterial({ color: 0xff2a14, toneMapped: false });
  const gT = glowTex(), tT = glowTex(255, 60, 30); car.glows = [];
  for (const s of [-1, 1]) {
    const l = new THREE.Mesh(new THREE.CircleGeometry(0.13, 16), lensM); l.position.set(s * 0.62, 0.86, -1.955); l.rotation.y = Math.PI; car.add(l);
    const sp = new THREE.Sprite(new THREE.SpriteMaterial({ map: gT, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, fog: false, toneMapped: false }));
    sp.position.set(s * 0.62, 0.86, -2.05); sp.scale.setScalar(1.6); car.add(sp); car.glows.push(sp);
    const tl = new THREE.Mesh(new THREE.PlaneGeometry(0.22, 0.12), tailM); tl.position.set(s * 0.7, 0.9, 1.955); car.add(tl);
    const ts = new THREE.Sprite(new THREE.SpriteMaterial({ map: tT, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, fog: false, opacity: 0.6 })); ts.position.set(s * 0.7, 0.9, 2.02); ts.scale.setScalar(0.7); car.add(ts);
    const spot = new THREE.SpotLight(0xfff0d8, 90, 45, 0.42, 0.55, 1.2); spot.position.set(s * 0.62, 0.86, -1.9); spot.target.position.set(s * 0.9, 0, -14); car.add(spot); car.add(spot.target);
    if (s < 0) { spot.castShadow = true; spot.shadow.mapSize.set(1024, 1024); spot.shadow.camera.near = 0.5; spot.shadow.camera.far = 40; spot.shadow.bias = -0.0008; }
  }
  // volumetric-looking beam cones (additive, soft)
  const coneMat = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
    uniforms: { uA: { value: 0.11 } },
    vertexShader: `varying float vY; varying vec3 vN; varying vec3 vV; void main(){ vY = uv.y; vec4 mv = modelViewMatrix * vec4(position, 1.0); vN = normalize(normalMatrix * normal); vV = normalize(-mv.xyz); gl_Position = projectionMatrix * mv; }`,
    fragmentShader: `uniform float uA; varying float vY; varying vec3 vN; varying vec3 vV; void main(){ float e = pow(abs(dot(vN, vV)), 1.5); float a = uA * pow(vY, 1.6) * e; gl_FragColor = vec4(vec3(1.0, 0.95, 0.85) * a, a); }` });
  for (const s of [-1, 1]) { const c = new THREE.Mesh(new THREE.ConeGeometry(3.2, 16, 24, 1, true), coneMat); c.rotation.x = -Math.PI / 2 - 0.06; c.position.set(s * 0.62, 0.86 - 0.4, -1.95 - 8); car.add(c); }
  return car;
}

export class Ending {
  constructor(renderer, quality = 'high') {
    this.r = renderer; this.t = 0; this.done = false; this.quality = quality;
    const S = this.scene = new THREE.Scene(); S.background = new THREE.Color(0x0a1020); S.fog = new THREE.FogExp2(0x0c1324, 0.032);
    this.cam = new THREE.PerspectiveCamera(58, innerWidth / innerHeight, 0.05, 200);
    S.add(new THREE.HemisphereLight(0x4a5a7a, 0x10141c, 0.9));
    const moon = new THREE.DirectionalLight(0xa8bcff, 0.75); moon.position.set(-30, 40, -20); moon.castShadow = true;
    const ms = quality === 'high' ? 2048 : 1024; moon.shadow.mapSize.set(ms, ms); Object.assign(moon.shadow.camera, { left: -30, right: 30, top: 30, bottom: -30, near: 1, far: 120 }); moon.shadow.bias = -0.0006; S.add(moon);
    const moonSp = new THREE.Sprite(new THREE.SpriteMaterial({ map: glowTex(200, 215, 255), fog: false, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); moonSp.position.set(-60, 60, -80); moonSp.scale.setScalar(14); moonSp.material.opacity = 0.6; S.add(moonSp);
    // ground with soft drifts
    const gg = new THREE.PlaneGeometry(240, 240, 120, 120); gg.rotateX(-Math.PI / 2); const p = gg.attributes.position;
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getZ(i), road = Math.max(0, 1 - Math.abs(x) / 4.5); p.setY(i, (Math.sin(x * 0.21) * Math.cos(z * 0.17) * 0.35 + Math.sin(x * 0.53 + z * 0.31) * 0.12) * (1 - road)); }
    gg.computeVertexNormals();
    const ground = new THREE.Mesh(gg, new THREE.MeshStandardMaterial({ map: snowGroundTex(), color: 0xdfe7f2, roughness: 0.92, metalness: 0 })); ground.receiveShadow = true; S.add(ground);
    const road = new THREE.Mesh(new THREE.PlaneGeometry(6, 240), new THREE.MeshStandardMaterial({ map: roadTex(), transparent: true, roughness: 0.85, depthWrite: false })); road.rotation.x = -Math.PI / 2; road.position.y = 0.02; road.receiveShadow = true; S.add(road);
    // pines
    const n = quality === 'high' ? 420 : 220, tg = pineGeometry(), mats = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.9, flatShading: true });
    const pines = new THREE.InstancedMesh(tg, mats, n); pines.castShadow = pines.receiveShadow = true; const m = new THREE.Matrix4(), q = new THREE.Quaternion();
    let k = 0; while (k < n) { const x = (rnd() - 0.5) * 160, z = (rnd() - 0.5) * 200 - 20; if (Math.abs(x) < 5.5 || (Math.abs(x - 6) < 5 && Math.abs(z - 3) < 6)) continue; const s = 0.8 + rnd() * 1.1;
      q.setFromAxisAngle(V(0, 1, 0), rnd() * 6.28); m.compose(V(x, -0.1, z), q, V(s, s * (0.9 + rnd() * 0.4), s)); pines.setMatrixAt(k++, m); }
    S.add(pines);
    // the plant behind (dark silhouette with the open lit door) — we look away from it, but it shows in the start pan
    const plant = new THREE.Mesh(new THREE.BoxGeometry(60, 18, 4), new THREE.MeshStandardMaterial({ color: 0x1b1e24, roughness: 1 })); plant.position.set(8, 9, 22); S.add(plant);
    const doorGlow = new THREE.Mesh(new THREE.PlaneGeometry(7.6, 10), new THREE.MeshBasicMaterial({ color: 0x8a6a3a, fog: false })); doorGlow.position.set(8, 5, 19.95); doorGlow.rotation.y = Math.PI; S.add(doorGlow);
    // falling snow (shader points, lit by the headlights)
    const N = quality === 'high' ? 9000 : 4000, sp = new Float32Array(N * 3), sd = new Float32Array(N);
    for (let i = 0; i < N; i++) { sp[i * 3] = (rnd() - 0.5) * 50; sp[i * 3 + 1] = rnd() * 16; sp[i * 3 + 2] = (rnd() - 0.5) * 50 - 6; sd[i] = rnd(); }
    const sg = new THREE.BufferGeometry(); sg.setAttribute('position', new THREE.BufferAttribute(sp, 3)); sg.setAttribute('aR', new THREE.BufferAttribute(sd, 1));
    this.snowU = { uT: { value: 0 }, uCar: { value: V(0, 0, -60) }, uCarDir: { value: V(0, 0, 1) }, uCam: { value: V() } };
    this.snow = new THREE.Points(sg, new THREE.ShaderMaterial({ uniforms: this.snowU, transparent: true, depthWrite: false,
      vertexShader: `attribute float aR; uniform float uT; uniform vec3 uCar; uniform vec3 uCarDir; uniform vec3 uCam; varying float vL; varying float vA;
        void main(){ vec3 p = position; p.y = mod(p.y - uT * (0.9 + aR * 0.7), 16.0); p.x += sin(uT * 0.7 + aR * 30.0) * 0.6 + uT * 0.25; p.z += cos(uT * 0.5 + aR * 17.0) * 0.4;
          p.x = uCam.x + mod(p.x - uCam.x + 25.0, 50.0) - 25.0; p.z = uCam.z + mod(p.z - uCam.z + 31.0, 50.0) - 31.0;
          vec3 d = p - uCar; float al = dot(d, uCarDir); float pr = length(d - al * uCarDir); vL = al > 0.0 ? (1.0 - smoothstep(0.2 + al * 0.25, 0.4 + al * 0.42, pr)) * exp(-al / 22.0) : 0.0;
          vec4 mv = viewMatrix * vec4(p, 1.0); gl_Position = projectionMatrix * mv; gl_PointSize = clamp((34.0 + aR * 30.0) / -mv.z, 1.5, 12.0); vA = smoothstep(60.0, 8.0, -mv.z); }`,
      fragmentShader: `varying float vL; varying float vA; void main(){ float r = length(gl_PointCoord - 0.5) * 2.0; float a = (1.0 - smoothstep(0.3, 1.0, r)) * vA * (0.7 + vL * 1.6); if (a < 0.01) discard; gl_FragColor = vec4(mix(vec3(0.62, 0.7, 0.85), vec3(1.0, 0.97, 0.9), vL) * (0.7 + vL * 1.8), a); }` }));
    this.snow.frustumCulled = false; S.add(this.snow);
    this.car = buildCar(); this.car.position.set(-1.1, 0, -70); S.add(this.car);
    // soft cold fill from the snow around Rakan so faces read against the headlights
    this.fill = new THREE.PointLight(0xc4d2ff, 6, 14, 1.4); S.add(this.fill);
    // the robot's eyes far in the trees, only during the last line
    const eyeM = new THREE.SpriteMaterial({ map: glowTex(255, 40, 30), fog: false, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false, opacity: 0 });
    this.eyes = [-0.13, 0.13].map(dx => { const e = new THREE.Sprite(eyeM); e.position.set(-14 + dx, 2.4, -24); e.scale.setScalar(0.35); S.add(e); return e; }); this.eyeM = eyeM;
    this.camBase = V(3.4, 1.66, 6.5);
  }
  async load() { try { this.sh = await Human.create('shamil', this.scene); this.sh.root.visible = false; this.sh.root.traverse(o => { if (o.isMesh) o.castShadow = true; }); } catch (e) { console.warn('ending: shamil load failed', e); this.sh = null; } return this; }
  start() { this.t = 0; this.wind = loop('wind', 0.35); this.engine = null; this.sndState = 0; }
  stopAudio() { for (const s of [this.wind, this.engine]) if (s && s.isPlaying) s.stop(); }
  update(dt) {
    const t = (this.t += dt), car = this.car, cam = this.cam;
    // car: approach (0..7 s) with ease-out, park beside the camera
    const T_ARR = 7.0, k = Math.min(1, t / T_ARR), e = 1 - Math.pow(1 - k, 2.6), z = -70 + (-4.5 - -70) * e;
    car.position.z = z; for (const w of car.wheels) w.rotation.x -= (k < 1 ? (72.2 * 2.6 * Math.pow(1 - k, 1.6) / T_ARR) * dt / 0.4 : 0);
    if (!this.engine && t > 0.2) this.engine = loop('engine', 0.0, null, { rate: 1.0 });
    if (this.engine && this.engine.setVolume) { this.engine.setVolume(Math.min(0.45, 0.06 + e * 0.4) * (t > 9.5 ? Math.max(0, 1 - (t - 9.5)) : 1)); this.engine.setPlaybackRate(k < 1 ? 1.25 - 0.4 * e : 0.8); }
    this.snowU.uCar.value.set(car.position.x, 0.86, car.position.z - 1.9); this.snowU.uCarDir.value.set(0.03, -0.06, -1).normalize(); this.snowU.uT.value = t;
    // car faces -z (front) but drives toward +z? -> it comes from the forest at -z towards us: rotate 180°
    car.rotation.y = Math.PI; this.snowU.uCarDir.value.set(-0.03, -0.06, 1).normalize(); this.snowU.uCar.value.set(car.position.x, 0.86, car.position.z + 1.9);
    // door + Shamil
    const T_DOOR = 8.1, T_OUT = 8.6, T_WAVE = 10.6, T_TEXT = 13.2;
    const dk = Math.min(1, Math.max(0, (t - T_DOOR) / 0.6)); car.door.rotation.y = -1.1 * (1 - Math.pow(1 - dk, 3)) * (t > T_WAVE + 4 ? 1 : 1);
    if (this.sndState === 0 && t > T_DOOR) { this.sndState = 1; oneShot('carDoor', 0.6); }
    const sh = this.sh;
    if (sh) {
      const camPos = cam.position; sh.root.visible = t > T_OUT;
      if (t > T_OUT) {
        // driver side faces the camera (car rotated 180°: its left (-x local) is world +x)
        const p0 = V(car.position.x + 1.35, 0, car.position.z - 0.3), p1 = V(2.5, 0, 4.0); const wk = Math.min(1, (t - T_OUT) / 1.9), we = wk * wk * (3 - 2 * wk);
        const pos = p0.clone().lerp(p1, we); const yaw = Math.atan2(camPos.x - pos.x, camPos.z - pos.z) + (wk < 1 ? 0 : 0);
        sh.place(pos.x, 0, pos.z, yaw); sh.look = V(camPos.x, camPos.y, camPos.z);
        sh.fx = { sway: 0.3 }; sh.face = {}; sh.reach = [];
        sh.evalClips(wk < 1 ? [{ t: T_OUT, clip: 'walk', fade: 0.2 }] : [{ t: T_OUT, clip: 'walk' }, { t: T_OUT + 1.9, clip: 'idle', fade: 0.4 }], t);
        const ww = Math.min(1, Math.max(0, (t - T_WAVE) / 0.5)) * (t > T_TEXT + 1.5 ? Math.max(0, 1 - (t - T_TEXT - 1.5) / 0.6) : 1);
        if (ww > 0) { sh.fx.wave = ww; sh.face.smile = 0.9 * ww; sh.face.browUp = 0.3 * ww; }
        if (t > T_TEXT + 1.2) { sh.fx.nod = 0.6; sh.face.smile = 0.7; }
        sh.update(t, dt);
      }
    }
    // camera: Rakan standing at the edge of the road, breathing; slight drift toward Shamil at the reunion
    const bre = Math.sin(t * 1.6) * 0.012, sway = Math.sin(t * 0.7) * 0.01;
    const push = Math.min(1, Math.max(0, (t - T_WAVE) / 4)); cam.position.copy(this.camBase).add(V(-0.25 * push, bre, -0.6 * push));
    this.fill.position.set(cam.position.x - 0.3, 2.4, cam.position.z - 0.6);
    const lookCar = V(car.position.x * 0.6, 1.2, Math.min(car.position.z, -4)), lookSh = sh && sh.root.visible ? sh.headPos() : lookCar;
    const lw = Math.min(1, Math.max(0, (t - T_OUT - 0.4) / 1.6)); const look = lookCar.clone().lerp(lookSh, lw);
    if (t < 1.5) look.lerp(V(-3, 2.2, -30), 1 - t / 1.5);
    cam.lookAt(look); cam.rotateZ(sway); cam.aspect = innerWidth / innerHeight; cam.updateProjectionMatrix();
    this.snowU.uCam.value.copy(cam.position);
    // robot eyes during the final line
    this.eyeM.opacity = Math.min(1, Math.max(0, (t - T_TEXT) / 1.5)) * (0.75 + 0.25 * Math.sin(t * 3)) * (t > T_TEXT + 5.2 ? Math.max(0, 1 - (t - T_TEXT - 5.2)) : 1);
    this.T_TEXT = T_TEXT;
    this.r.render(this.scene, cam);
  }
}
