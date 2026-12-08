// CCTV: small render targets updated round-robin (~8 fps each), night-vision shader,
// 4 CRT monitors on the security desk, and a full-screen grid/enlarge overlay.
import * as THREE from 'three';
import { CCTV_W, CCTV_H, CCTV_FPS } from '../config.js';
import { UPPER } from './factoryLayout.js';
import { steamUniforms } from './pipes.js';

export const CCTV_DEFS = [
  { label: 'CAM 01 · ЦЕХ №3', ar: 'صالة الإنتاج', pos: [20.8, 13.4, 47.2], look: [58, 0.5, 18] },
  { label: 'CAM 02 · СТОЛОВАЯ', ar: 'المقصف', pos: [4.6, 5.4, 16.6], look: [12, 0.6, 30] },
  { label: 'CAM 03 · ТРУБЫ ЮГ', ar: 'أنابيب الجدار الجنوبي', pos: [32, 5.6, 36.45], look: [34, 1.0, 47.4] },
  { label: 'CAM 04 · КОТЕЛЬНАЯ', ar: 'صالة الغلايات', pos: [79.3, 10.2, 75.3], look: [45, 0.5, 58] },
];

const NV_VERT = `varying vec2 vUv; void main(){ vUv=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`;
const NV_FRAG = `uniform sampler2D tex; uniform float uTime; uniform float uAlert; uniform float uSeed; uniform float uStatic; varying vec2 vUv;
  float h(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
  void main(){ vec2 uv=vUv; uv.x+= (h(vec2(floor(uv.y*90.),floor(uTime*12.)))-0.5)*0.004; // line jitter
    vec3 c=texture2D(tex,uv).rgb; float l=dot(c,vec3(0.3,0.59,0.11)); l=1.0-exp(-l*5.2); l=pow(l,0.85);
    float n=h(uv*vec2(320.,180.)+floor(uTime*24.)+uSeed); l+= (n-0.5)*0.26; l*=0.86+0.14*sin(uv.y*CCTV_H*3.14159);
    float roll=smoothstep(0.0,0.04,abs(fract(uv.y-uTime*0.11)-0.5)); l*=0.9+0.1*roll;
    vec2 q=uv-0.5; l*=1.0-dot(q,q)*1.4;
    vec3 col=vec3(0.32,1.0,0.42)*l*1.05+vec3(0.01,0.03,0.015);
    float blink=step(0.0,sin(uTime*9.0))*uAlert; float border=step(0.47,max(abs(q.x),abs(q.y)));
    col=mix(col,vec3(1.0,0.12,0.06),border*blink); col=mix(col,vec3(n),uStatic);
    gl_FragColor=vec4(col,1.0); }`.replace('CCTV_H', CCTV_H.toFixed(1));

function nvMaterial(tex, seed) {
  return new THREE.ShaderMaterial({ uniforms: { tex: { value: tex }, uTime: { value: 0 }, uAlert: { value: 0 }, uSeed: { value: seed }, uStatic: { value: 0 } }, vertexShader: NV_VERT, fragmentShader: NV_FRAG, toneMapped: false });
}

function labelTex() {
  const c = document.createElement('canvas'); c.width = 256; c.height = 40; const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return { c, t };
}

export class CCTV {
  constructor(scene, renderer) {
    this.scene = scene; this.renderer = renderer; this.t = 0; this.next = 0; this.feeds = [];
    this.alerts = new Array(CCTV_DEFS.length).fill(0);
    const housing = new THREE.MeshStandardMaterial({ color: 0xbfbfb4, roughness: 0.6, metalness: 0.3 });
    const lens = new THREE.MeshStandardMaterial({ color: 0x050505, roughness: 0.1, metalness: 0.9 });
    const led = new THREE.MeshBasicMaterial({ color: 0xff1a0a });
    CCTV_DEFS.forEach((d, i) => {
      const cam = new THREE.PerspectiveCamera(64, CCTV_W / CCTV_H, 0.2, 90); cam.position.set(...d.pos); cam.lookAt(...d.look);
      const rt = new THREE.WebGLRenderTarget(CCTV_W, CCTV_H, { type: THREE.HalfFloatType, depthBuffer: true });
      // body in the world
      const body = new THREE.Group(); body.position.copy(cam.position); body.quaternion.copy(cam.quaternion);
      const b = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.16, 0.38), housing); b.position.z = 0.12; body.add(b);
      const l = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.06, 12), lens); l.rotation.x = Math.PI / 2; l.position.z = -0.08; body.add(l);
      const e = new THREE.Mesh(new THREE.SphereGeometry(0.015, 6, 6), led); e.position.set(0.06, 0.06, -0.07); body.add(e);
      scene.add(body);
      this.feeds.push({ def: d, cam, rt, last: -1, monMat: nvMaterial(rt.texture, i * 13.7), ovMat: nvMaterial(rt.texture, i * 7.3), label: labelTex(), labelState: '' });
    });
    // IR illuminator: one shadowless spot that rides along with whichever camera is rendering
    this.ir = new THREE.SpotLight(0xffffff, 0, 45, 0.8, 0.85, 1.1); scene.add(this.ir); scene.add(this.ir.target);
    this.buildMonitors(scene);
    this.buildOverlay();
    this.mode = 'off'; this.enlarged = -1;
  }
  buildMonitors(scene) {
    const F = UPPER, crt = new THREE.MeshStandardMaterial({ color: 0x2b2a27, roughness: 0.55, metalness: 0.2 });
    this.monitorMeshes = [];
    const xs = [40.6, 42.9, 45.1, 47.4];
    this.feeds.forEach((f, i) => {
      const x = xs[i], y = F + 0.79 + 0.36, z = 11.35;
      const box = new THREE.Mesh(new THREE.BoxGeometry(0.95, 0.72, 0.62), crt); box.position.set(x, y, z + 0.05); box.castShadow = box.receiveShadow = true; scene.add(box);
      const back = new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.45, 0.3), crt); back.position.set(x, y, z + 0.45); scene.add(back);
      const scr = new THREE.Mesh(new THREE.PlaneGeometry(0.8, 0.45), f.monMat); scr.position.set(x, y + 0.02, z - 0.265); scr.rotation.y = Math.PI; scene.add(scr);
      scr.userData.feed = i; this.monitorMeshes.push(scr);
      const lab = new THREE.Mesh(new THREE.PlaneGeometry(0.8, 0.125), new THREE.MeshBasicMaterial({ map: f.label.t, transparent: true, toneMapped: false }));
      lab.position.set(x, y + 0.18, z - 0.268); lab.rotation.y = Math.PI; scene.add(lab);
    });
    // faint monitor glow onto desk / face (one small light, no shadow)
    this.glow = new THREE.PointLight(0x58ff7a, 0.45, 4.5, 2); this.glow.position.set(44, F + 1.3, 10.6); scene.add(this.glow);
    this.center = new THREE.Vector3(44, F + 1.2, 10.5);
    // faint green monitor spill seen through the security windows from the hall (fog-free beacon for the player)
    const gc = document.createElement('canvas'); gc.width = gc.height = 64; const gg = gc.getContext('2d'), gr = gg.createRadialGradient(32, 32, 0, 32, 32, 32);
    gr.addColorStop(0, 'rgba(90,255,120,0.9)'); gr.addColorStop(1, 'rgba(0,80,20,0)'); gg.fillStyle = gr; gg.fillRect(0, 0, 64, 64);
    const spill = new THREE.Sprite(new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(gc), blending: THREE.AdditiveBlending, depthWrite: false, fog: false, transparent: true, opacity: 0.35 }));
    spill.position.set(44, F + 1.6, 10.9); spill.scale.set(9, 2.6, 1); scene.add(spill);
  }
  drawLabel(i, now) {
    const f = this.feeds[i], blink = Math.sin(now * 6) > 0, alert = this.alerts[i];
    const state = (alert ? 'A' : 'N') + (blink ? 1 : 0) + Math.floor(now) % 60;
    if (state === f.labelState) return; f.labelState = state;
    const g = f.label.c.getContext('2d'); g.clearRect(0, 0, 256, 40);
    g.font = '600 15px "Noto Sans", monospace'; g.fillStyle = '#c8ffd0'; g.fillText(f.def.label, 8, 17);
    g.fillStyle = blink ? '#ff3b2a' : '#5a1a14'; g.beginPath(); g.arc(236, 12, 5, 0, 7); g.fill();
    if (alert && blink) { g.fillStyle = '#ff3b2a'; g.font = '700 15px "Noto Sans", sans-serif'; g.fillText('⚠ ПАР / بخار', 8, 36); }
    f.label.t.needsUpdate = true;
  }
  buildOverlay() {
    this.ovScene = new THREE.Scene(); this.ovCam = new THREE.OrthographicCamera(0, 1, 1, 0, -1, 1);
    this.quads = this.feeds.map(f => { const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), f.ovMat); this.ovScene.add(m); return m; });
    const root = this.dom = document.getElementById('cctv');
    this.cells = this.feeds.map((f, i) => {
      const el = document.createElement('button'); el.className = 'cctv-cell'; el.innerHTML = `<span class="lab">${f.def.label}</span><span class="ar">${f.def.ar}</span><span class="rec">● REC</span><span class="ts"></span><span class="warn">⚠ بخار! أنبوب مكسور</span>`;
      el.addEventListener('click', ev => { ev.stopPropagation(); this.enlarged = this.enlarged === i ? -1 : i; this.layout(); });
      root.appendChild(el); return el;
    });
    document.getElementById('cctvClose').addEventListener('click', ev => { ev.stopPropagation(); this.close(); });
  }
  shutdown() { // 5 AM: the cameras die (monitors go black, no more feeds)
    if (this.dead) return; this.dead = true; if (this.mode === 'on') this.close();
    const c = document.createElement('canvas'); c.width = 256; c.height = 144; const g = c.getContext('2d'); g.fillStyle = '#030404'; g.fillRect(0, 0, 256, 144);
    g.fillStyle = '#5a1a14'; g.font = '700 22px Kufi,sans-serif'; g.textAlign = 'center'; g.direction = 'rtl'; g.fillText('لا توجد إشارة', 128, 80);
    const black = new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(c) }); black.map.colorSpace = THREE.SRGBColorSpace;
    for (const m of this.monitorMeshes) m.material = black;
    this.glow.intensity = 0; this.scene.traverse(o => { if (o.isSprite && o.position.x === 44 && Math.abs(o.position.z - 10.9) < 0.01) o.visible = false; });
  }
  open(i = -1) { if (this.dead) return; this.mode = 'on'; this.enlarged = i; this.dom.classList.add('show'); this.layout(); this.onToggle && this.onToggle(true); }
  close() { this.mode = 'off'; this.dom.classList.remove('show'); this.onToggle && this.onToggle(false); }
  layout() {
    const W = innerWidth, H = innerHeight; this.ovCam.right = W; this.ovCam.top = H; this.ovCam.updateProjectionMatrix();
    const safeL = 70, safeR = 70, top = 44, bottom = 20; const aw = W - safeL - safeR, ah = H - top - bottom;
    const rects = [];
    if (this.enlarged >= 0) {
      let w = aw, h = w * 9 / 16; if (h > ah) { h = ah; w = h * 16 / 9; }
      this.feeds.forEach((f, i) => rects.push(i === this.enlarged ? [safeL + (aw - w) / 2, top + (ah - h) / 2, w, h] : null));
    } else {
      const gap = 10; let w = (aw - gap) / 2, h = w * 9 / 16; if (h * 2 + gap > ah) { h = (ah - gap) / 2; w = h * 16 / 9; }
      const x0 = safeL + (aw - (w * 2 + gap)) / 2, y0 = top + (ah - (h * 2 + gap)) / 2;
      this.feeds.forEach((f, i) => rects.push([x0 + (i % 2) * (w + gap), y0 + Math.floor(i / 2) * (h + gap), w, h]));
    }
    rects.forEach((r, i) => {
      const q = this.quads[i], el = this.cells[i];
      if (!r) { q.visible = false; el.style.display = 'none'; return; }
      q.visible = true; q.scale.set(r[2], r[3], 1); q.position.set(r[0] + r[2] / 2, H - (r[1] + r[3] / 2), 0);
      Object.assign(el.style, { display: 'block', left: r[0] + 'px', top: r[1] + 'px', width: r[2] + 'px', height: r[3] + 'px' });
    });
    this.rects = rects;
  }
  setAlert(i, on) { this.alerts[i] = on ? 1 : 0; this.feeds[i].monMat.uniforms.uAlert.value = this.feeds[i].ovMat.uniforms.uAlert.value = on ? 1 : 0; this.cells[i].classList.toggle('alert', !!on); }
  // Render 1 feed per frame (round-robin) when someone can see the monitors.
  update(dt, playerPos, env, clockText) {
    if (this.dead) return;
    this.t += dt;
    const near = Math.hypot(playerPos.x - this.center.x, playerPos.z - this.center.z) < 14;
    for (const f of this.feeds) { f.monMat.uniforms.uTime.value = f.ovMat.uniforms.uTime.value = this.t; }
    this.glow.intensity = 0.45;
    if (!near && this.mode === 'off') return;
    this.feeds.forEach((f, i) => this.drawLabel(i, this.t));
    if (this.mode === 'on') this.cells.forEach(c => c.querySelector('.ts').textContent = clockText);
    const per = 1 / CCTV_FPS, budget = this.mode === 'on' ? 2 : 1;
    for (let k = 0, done = 0; k < this.feeds.length && done < budget; k++) {
      const i = (this.next + k) % this.feeds.length, f = this.feeds[i];
      if (this.mode === 'on' && this.enlarged >= 0 && i !== this.enlarged) continue;
      if (this.t - f.last < per) continue;
      this.renderFeed(f, env); f.last = this.t; done++; this.next = (i + 1) % this.feeds.length;
    }
  }
  renderFeed(f, env) {
    const r = this.renderer, s = this.scene;
    const keep = [env.amb.intensity, env.hemi.intensity, s.fog.density, env.viewModel.visible], kc = env.amb.color.getHex();
    env.amb.color.setHex(0xffffff); env.amb.intensity = 0.7; env.hemi.intensity = 0.45;
    this.ir.position.copy(f.cam.position); f.cam.getWorldDirection(this.ir.target.position); this.ir.target.position.multiplyScalar(5).add(f.cam.position); this.ir.target.updateMatrixWorld(); this.ir.intensity = 140; s.fog.density = 0.022; env.viewModel.visible = false; steamUniforms.uNV.value = 1; this.monitorMeshes.forEach(m => m.visible = false);
    r.shadowMap.autoUpdate = false; r.setRenderTarget(f.rt); r.clear(); r.render(s, f.cam); r.setRenderTarget(null); r.shadowMap.autoUpdate = true;
    [env.amb.intensity, env.hemi.intensity, s.fog.density, env.viewModel.visible] = keep; env.amb.color.setHex(kc); this.ir.intensity = 0; steamUniforms.uNV.value = 0; this.monitorMeshes.forEach(m => m.visible = true);
  }
  renderOverlay() { if (this.mode !== 'on') return; const r = this.renderer; r.autoClear = false; r.clearDepth(); r.render(this.ovScene, this.ovCam); r.autoClear = true; }
  pickMonitor(raycaster) { const hit = raycaster.intersectObjects(this.monitorMeshes)[0]; return hit && hit.distance < 4.5 ? hit.object.userData.feed : -1; }
}
