// Lighting: camera-attached flashlight (hot cone + faint spill, soft shadows, flicker, lagging sway),
// near-black fog, very low ambient, a small pool of red alarm-beacon point lights, dust motes lit by the beam.
import * as THREE from 'three';

export const FOG_COLOR = 0x030405, FOG_DENSITY = 0.05, AMBIENT = 0.06;

export function setupAtmosphere(scene) {
  scene.background = new THREE.Color(FOG_COLOR);
  scene.fog = new THREE.FogExp2(FOG_COLOR, FOG_DENSITY);
  const amb = new THREE.AmbientLight(0x1a2030, AMBIENT); scene.add(amb);
  const hemi = new THREE.HemisphereLight(0x1b2230, 0x0a0806, 0.03); scene.add(hemi);
  return { amb, hemi };
}

// Light cookie for the flashlight: a dirty lens and a cheap reflector — off-centre hot spot, a brighter
// reflector ring, uneven soft edge, smudges and a wipe streak. Drawn once on a canvas (original).
function flashlightCookie() {
  const N = 256, c = document.createElement('canvas'); c.width = c.height = N; const g = c.getContext('2d');
  g.fillStyle = '#000'; g.fillRect(0, 0, N, N);
  let seed = 3; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const rg = g.createRadialGradient(N * 0.53, N * 0.47, 0, N * 0.5, N * 0.5, N * 0.5);
  rg.addColorStop(0, 'rgb(255,250,240)'); rg.addColorStop(0.16, 'rgb(235,236,238)'); rg.addColorStop(0.34, 'rgb(150,156,166)');
  rg.addColorStop(0.42, 'rgb(185,190,200)'); rg.addColorStop(0.5, 'rgb(120,126,136)'); rg.addColorStop(0.78, 'rgb(46,50,58)'); rg.addColorStop(1, 'rgb(0,0,0)');
  g.fillStyle = rg; g.fillRect(0, 0, N, N);
  g.globalCompositeOperation = 'multiply';
  for (let i = 0; i < 26; i++) {
    const x = N * (0.2 + rnd() * 0.6), y = N * (0.2 + rnd() * 0.6), r = 4 + rnd() * 22, a = 0.55 + rnd() * 0.4;
    const sg = g.createRadialGradient(x, y, 0, x, y, r); const v = Math.round(255 * a);
    sg.addColorStop(0, `rgb(${v},${v},${v})`); sg.addColorStop(1, 'rgb(255,255,255)'); g.fillStyle = sg; g.fillRect(x - r, y - r, r * 2, r * 2);
  }
  g.strokeStyle = 'rgb(170,170,170)'; g.lineWidth = 5; g.beginPath(); g.moveTo(N * 0.25, N * 0.62); g.bezierCurveTo(N * 0.4, N * 0.52, N * 0.55, N * 0.7, N * 0.8, N * 0.58); g.stroke();
  g.globalCompositeOperation = 'source-over';
  // uneven, slightly elliptical outer cut-off
  const mk = g.createRadialGradient(N * 0.5, N * 0.5, N * 0.36, N * 0.5, N * 0.5, N * 0.5);
  mk.addColorStop(0, 'rgba(0,0,0,0)'); mk.addColorStop(1, 'rgba(0,0,0,1)'); g.fillStyle = mk; g.fillRect(0, 0, N, N);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}

export class Flashlight {
  constructor(scene) {
    this.rig = new THREE.Object3D(); scene.add(this.rig);
    this.hot = new THREE.SpotLight(0xf2f5ff, 70, 36, THREE.MathUtils.degToRad(24), 0.35, 1.0);
    this.hot.castShadow = true; this.hot.shadow.mapSize.set(1024, 1024); this.hot.shadow.camera.near = 0.15; this.hot.shadow.camera.far = 32;
    this.hot.shadow.bias = -0.0004; this.hot.shadow.normalBias = 0.02; this.hot.shadow.radius = 3;
    this.hot.map = flashlightCookie();
    this.spill = new THREE.SpotLight(0xdfe6f2, 5, 14, THREE.MathUtils.degToRad(42), 0.95, 1.8);
    for (const l of [this.hot, this.spill]) { l.position.set(0, 0, 0); this.rig.add(l); l.target.position.set(0, 0, -6); this.rig.add(l.target); }
    this.on = true; this.base = 70; this.k = 1; this.extFlicker = 1; this.dip = 0; this.nextDip = 12 + Math.random() * 20; this.t = 0;
    this.q = new THREE.Quaternion(); this.offset = new THREE.Vector3(0.105, -0.105, -0.385); // at the held flashlight's lens (viewModel LENS_VIEW)
    this.dir = new THREE.Vector3(); this.cosCone = Math.cos(THREE.MathUtils.degToRad(26));
  }
  update(dt, cam) {
    this.t += dt;
    // sway: the beam trails the view by ~80 ms
    this.q.slerp(cam.quaternion, 1 - Math.exp(-dt / 0.08));
    this.rig.quaternion.copy(this.q);
    this.rig.position.copy(this.offset).applyQuaternion(this.q).add(cam.position);
    // flicker: tiny constant shimmer + a rare short dip
    this.nextDip -= dt;
    if (this.nextDip < 0) { this.dip = 0.35 + Math.random() * 0.3; this.nextDip = 15 + Math.random() * 30; }
    this.dip = Math.max(0, this.dip - dt);
    const shimmer = 0.97 + 0.03 * Math.sin(this.t * 37) * Math.sin(this.t * 13.3);
    const dipK = this.dip > 0 ? (0.25 + 0.75 * Math.abs(Math.sin(this.dip * 40))) : 1;
    const k = this.on ? shimmer * dipK * this.extFlicker : 0; this.k = k;
    this.hot.intensity = this.base * k; this.spill.intensity = 3 * k;
    this.dir.set(0, 0, -1).applyQuaternion(this.q);
  }
}

// Red rotating alarm beacons. Only POOL lights exist (rotating SpotLights, no shadows); they jump to the beacons
// nearest the player. When the alarm system dies at 2 AM most beacons go dark, but the battery-backed emergency
// ones (every 4th) keep turning, weaker and stuttering — the hall is never fully without red.
export class Beacons {
  constructor(scene, positions, pool = 4) {
    this.positions = positions.map(p => new THREE.Vector3(...p));
    this.mat = new THREE.MeshStandardMaterial({ color: 0x400806, emissive: 0xff2a10, emissiveIntensity: 1, roughness: 0.4, fog: false });
    const hc = document.createElement('canvas'); hc.width = hc.height = 64; const hg = hc.getContext('2d'); const grd = hg.createRadialGradient(32, 32, 0, 32, 32, 32);
    grd.addColorStop(0, 'rgba(255,60,30,1)'); grd.addColorStop(0.25, 'rgba(255,30,10,0.35)'); grd.addColorStop(1, 'rgba(255,0,0,0)'); hg.fillStyle = grd; hg.fillRect(0, 0, 64, 64);
    this.haloMat = new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(hc), color: 0xff3018, blending: THREE.AdditiveBlending, depthWrite: false, fog: false, transparent: true });
    const housing = new THREE.MeshStandardMaterial({ color: 0x1c1c1c, roughness: 0.6, metalness: 0.6 });
    const g = new THREE.CylinderGeometry(0.11, 0.13, 0.2, 12), gb = new THREE.CylinderGeometry(0.15, 0.15, 0.06, 12);
    this.meshes = []; this.halos = [];
    for (const p of this.positions) {
      const m = new THREE.Mesh(g, this.mat); m.position.copy(p); scene.add(m);
      const b = new THREE.Mesh(gb, housing); b.position.copy(p).y -= 0.12; scene.add(b); this.meshes.push(m);
      const h = new THREE.Sprite(this.haloMat); h.position.copy(p); h.scale.setScalar(2.6); scene.add(h); this.halos.push(h);
    }
    this.lights = [];
    for (let i = 0; i < pool; i++) {
      const l = new THREE.SpotLight(0xff1808, 0, 16, 0.42, 0.55, 1.5); l.castShadow = false; scene.add(l); scene.add(l.target); l.userData.idx = 0; this.lights.push(l);
    }
    this.t = 0; this.acc = 1; this.level = 1; this.nearest = 0; this.angle = 0;
  }
  levelOf(i) {
    if (this.level > 0) return this.level;
    if (i % 4 !== 0) return 0;
    const st = Math.sin(this.t * 3.1 + i) * Math.sin(this.t * 7.7 + i * 2.0);   // battery stutter
    return st > 0.85 ? 0.05 : 0.38;
  }
  update(dt, playerPos) {
    this.t += dt; this.acc += dt;
    if (this.acc > 0.4) {
      this.acc = 0;
      const sorted = this.positions.map((p, i) => [p.distanceToSquared(playerPos) + (this.levelOf(i) > 0 ? 0 : 1e6), i]).sort((a, b) => a[0] - b[0]);
      this.lights.forEach((l, k) => { l.userData.idx = sorted[k][1]; l.position.copy(this.positions[sorted[k][1]]).add(new THREE.Vector3(0, -0.2, 0)); });
      this.nearest = sorted[0][1];
    }
    this.angle = this.t * Math.PI * 2 * 0.75;    // 0.75 rev/s
    let maxL = 0;
    this.lights.forEach((l, k) => {
      const i = l.userData.idx, lv = this.levelOf(i), a = this.angle + i * 1.7;
      l.target.position.copy(l.position).add(new THREE.Vector3(Math.cos(a), -0.35, Math.sin(a)));
      l.intensity = 26 * lv; maxL = Math.max(maxL, lv);
    });
    for (let i = 0; i < this.halos.length; i++) {
      const lv = this.levelOf(i), a = this.angle + i * 1.7;
      const toP = this._v || (this._v = new THREE.Vector3()); toP.copy(playerPos).sub(this.positions[i]); toP.y = 0; toP.normalize();
      const face = Math.pow(Math.max(0, Math.cos(a) * toP.x + Math.sin(a) * toP.z), 6);   // flare when the mirror sweeps past you
      this.halos[i].material = this.haloMat; this.halos[i].visible = lv > 0;
      this.halos[i].scale.setScalar((1.6 + 3.2 * face) * (0.5 + 0.5 * lv));
    }
    this.haloMat.opacity = 0.75;
    this.mat.emissiveIntensity = 2.2 * maxL;
  }
  beam() { const i = this.nearest; return { pos: this.positions[i], angle: this.angle + i * 1.7, level: this.levelOf(i) }; }
}

// Failing fluorescent tubes (mess hall + service corridors). One InstancedMesh of tubes whose per-instance
// colour carries the flicker (HDR, so they bloom), plus a small pool of cold point lights on the nearest tubes.
export class Fluoro {
  constructor(scene, list, pool = 4) {
    this.list = list.map(([x, y, z, rot, kind]) => ({ p: new THREE.Vector3(x, y, z), rot, kind, v: 1, burst: 0, next: Math.random() * 3, on: kind !== 'dead' }));
    const tube = new THREE.CylinderGeometry(0.025, 0.025, 1.22, 8); tube.rotateZ(Math.PI / 2);
    const hous = new THREE.BoxGeometry(1.3, 0.06, 0.16); hous.translate(0, 0.05, 0);
    this.tubes = new THREE.InstancedMesh(tube, new THREE.MeshBasicMaterial({ color: 0xffffff, fog: false }), this.list.length);
    this.hous = new THREE.InstancedMesh(hous, new THREE.MeshStandardMaterial({ color: 0x2a2c2e, roughness: 0.7, metalness: 0.4 }), this.list.length);
    const m4 = new THREE.Matrix4(), q = new THREE.Quaternion();
    this.list.forEach((f, i) => { q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), f.rot); m4.compose(f.p, q, new THREE.Vector3(1, 1, 1)); this.tubes.setMatrixAt(i, m4); this.hous.setMatrixAt(i, m4); this.tubes.setColorAt(i, new THREE.Color(0, 0, 0)); });
    scene.add(this.tubes); scene.add(this.hous);
    this.lights = []; for (let i = 0; i < pool; i++) { const l = new THREE.PointLight(0xcfe6ff, 0, 14, 1.3); l.castShadow = false; scene.add(l); this.lights.push(l); }
    this.c = new THREE.Color(); this.t = 0;
  }
  update(dt, playerPos) {
    this.t += dt;
    for (const f of this.list) {
      f.next -= dt;
      if (f.kind === 'off') { f.v = 0; continue; }
      if (f.kind === 'dead') { if (f.next < 0) { f.burst = 0.08 + Math.random() * 0.15; f.next = 4 + Math.random() * 9; } f.burst -= dt; f.v = f.burst > 0 ? (Math.random() < 0.5 ? 0.8 : 0.1) : 0; }
      else if (f.kind === 'failing') {
        if (f.next < 0) { f.burst = 0.3 + Math.random() * 1.4; f.next = f.burst + 0.6 + Math.random() * 3.5; }
        f.burst -= dt; f.v = f.burst > 0 ? (Math.random() < 0.45 ? 0 : 0.4 + Math.random() * 0.8) : (f.next < 0.6 ? 0.0 : 0.9);
      } else f.v = 0.85 + 0.08 * Math.sin(this.t * 120.0 + f.p.x);   // steady with mains hum shimmer
    }
    this.list.forEach((f, i) => { this.c.setRGB(0.75 * f.v * 2.6, 0.9 * f.v * 2.6, 1.0 * f.v * 2.6); this.tubes.setColorAt(i, this.c); });
    this.tubes.instanceColor.needsUpdate = true;
    const ranked = this.list.map((f, i) => [f.p.distanceToSquared(playerPos), i]).sort((a, b) => a[0] - b[0]);
    this.lights.forEach((l, k) => { const f = this.list[ranked[k][1]]; l.position.copy(f.p).y -= 0.15; l.intensity = 16 * f.v; });
  }
}

// Dust motes floating in a box around the camera; only the ones inside the beam are visible.
export class Dust {
  constructor(scene, n = 420) {
    const pos = new Float32Array(n * 3), seed = new Float32Array(n);
    for (let i = 0; i < n; i++) { pos[i * 3] = (Math.random() - 0.5) * 8; pos[i * 3 + 1] = (Math.random() - 0.5) * 5; pos[i * 3 + 2] = (Math.random() - 0.5) * 8; seed[i] = Math.random(); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('seed', new THREE.BufferAttribute(seed, 1));
    this.u = { uTime: { value: 0 }, uCam: { value: new THREE.Vector3() }, uFlPos: { value: new THREE.Vector3() }, uFlDir: { value: new THREE.Vector3(0, 0, -1) }, uOn: { value: 1 }, uPx: { value: 1 } };
    const mat = new THREE.ShaderMaterial({
      uniforms: this.u, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
      vertexShader: `attribute float seed; uniform float uTime; uniform vec3 uCam; uniform vec3 uFlPos; uniform vec3 uFlDir; uniform float uOn; uniform float uPx; varying float vA;
        void main(){ vec3 box=vec3(8.,5.,8.); vec3 p=position+vec3(sin(uTime*0.07+seed*40.)*0.6, uTime*(0.02+seed*0.03), cos(uTime*0.05+seed*30.)*0.6);
          p=mod(p-uCam+box*0.5,box)-box*0.5+uCam; vec3 d=p-uFlPos; float dist=length(d); float c=dot(d/dist,uFlDir);
          vA=smoothstep(0.90,0.985,c)*smoothstep(9.,1.,dist)*smoothstep(0.25,0.8,dist)*uOn*(0.4+0.6*seed);
          vec4 mv=viewMatrix*vec4(p,1.); gl_Position=projectionMatrix*mv; gl_PointSize=min(5.0, uPx*(1.6+seed*1.8)*(3.0/ -mv.z)); vA*=smoothstep(0.7,1.4,-mv.z); }`,
      fragmentShader: `varying float vA; void main(){ vec2 q=gl_PointCoord-0.5; float a=smoothstep(0.5,0.0,length(q))*vA; gl_FragColor=vec4(1.,0.95,0.82,a*0.55); }`,
    });
    this.points = new THREE.Points(g, mat); this.points.frustumCulled = false; scene.add(this.points);
  }
  update(dt, cam, fl) {
    this.u.uTime.value += dt; this.u.uCam.value.copy(cam.position); this.u.uFlPos.value.copy(fl.rig.position); this.u.uFlDir.value.copy(fl.dir); this.u.uOn.value = fl.on ? 1 : 0;
  }
}
