// M4 night systems: 4 AM (flashlight dies, fires, sprint + stamina, the 5-round pistol, immunity),
// 5 AM (cameras die, the commander's call on a phone in the left hand, pipes no longer a task, collapse rumbles,
// exit on the minimap), 5:21 (the big door rolls up, clock freezes, real silence, then the original piano,
// silent always-tracking chase) and the escape into the snowy forest ending.
import * as THREE from 'three';
import { oneShot, playBuf, loadVoice, audio, loop } from '../core/audio.js';
import { Fires } from './fire.js';
import { Ending } from './ending.js';

const TXT_UGH = 'اف! ما يسوي شي!';
const TXT_END = 'مبرووك! هربت مني. . . مير تران اشوفك هههههههههه!';
export const DOOR_MIN = 5 * 60 + 21;       // the big door opens and the clock freezes here
const SLOW_GAME_MIN = 2;                   // each pistol hit slows the robot for 2 in-game minutes
const IMMUNE_MIN = 4 * 60 + 45;            // the robot becomes immune at 4:45 at the latest
const V = (x, y, z) => new THREE.Vector3(x, y, z);

function pistolModel() {
  const g = new THREE.Group();
  const steel = new THREE.MeshStandardMaterial({ color: 0x1a1b1d, roughness: 0.45, metalness: 0.7 });
  const poly = new THREE.MeshStandardMaterial({ color: 0x141517, roughness: 0.75, metalness: 0.1 });
  const box = (m, w, h, d, x, y, z, rx = 0) => { const o = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), m); o.position.set(x, y, z); o.rotation.x = rx; o.layers.set(1); g.add(o); return o; };
  box(steel, 0.026, 0.03, 0.17, 0, 0.034, -0.05);       // slide
  box(poly, 0.024, 0.02, 0.15, 0, 0.012, -0.045);       // frame
  box(poly, 0.024, 0.085, 0.034, 0, -0.025, 0.012, 0.28); // grip (mostly hidden in the fist)
  box(steel, 0.006, 0.008, 0.01, 0, 0.053, -0.125);     // front sight
  box(steel, 0.02, 0.008, 0.01, 0, 0.053, 0.025);       // rear sight
  const barrel = new THREE.Mesh(new THREE.CylinderGeometry(0.006, 0.006, 0.012, 10).rotateX(Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0x050505 })); barrel.position.set(0, 0.036, -0.136); barrel.layers.set(1); g.add(barrel);
  for (let i = 0; i < 7; i++) box(steel, 0.027, 0.022, 0.003, 0, 0.036, 0.0 + i * 0.006 - 0.005); // slide serrations
  g.muzzle = V(0, 0.036, -0.15);
  return g;
}
function flashSprite() {
  const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d');
  const gr = g.createRadialGradient(64, 64, 0, 64, 64, 64); gr.addColorStop(0, 'rgba(255,250,220,1)'); gr.addColorStop(0.25, 'rgba(255,190,90,0.9)'); gr.addColorStop(1, 'rgba(255,120,30,0)');
  g.fillStyle = gr; g.translate(64, 64); for (let i = 0; i < 6; i++) { g.rotate(Math.PI / 3); g.beginPath(); g.moveTo(-8, 0); g.lineTo(0, -62); g.lineTo(8, 0); g.fill(); } g.beginPath(); g.arc(0, 0, 30, 0, 7); g.fill();
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(c), blending: THREE.AdditiveBlending, depthTest: false, depthWrite: false, transparent: true, toneMapped: false, fog: false }));
  s.layers.set(1); s.renderOrder = 999; s.visible = false; return s;
}
// commander's incoming call: drawn on a canvas (silhouette avatar, name, call state)
function phoneScreen() {
  const W = 256, H = 512, c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d'); const tex = new THREE.CanvasTexture(c); tex.colorSpace = THREE.SRGBColorSpace;
  const draw = (state, secs, flash) => {
    const gr = g.createLinearGradient(0, 0, 0, H); gr.addColorStop(0, flash ? '#1f4a2c' : '#10202a'); gr.addColorStop(1, '#05080c'); g.fillStyle = gr; g.fillRect(0, 0, W, H);
    g.fillStyle = 'rgba(255,255,255,0.7)'; g.font = '600 15px "Noto Sans",sans-serif'; g.textAlign = 'left'; g.fillText('05:00', 14, 24); g.textAlign = 'right'; g.fillText('▮▮▮▯  37%', W - 12, 24);
    g.save(); g.translate(W / 2, 170); g.fillStyle = flash ? '#4f8a5e' : '#3a5566'; g.beginPath(); g.arc(0, 0, 72, 0, 7); g.fill();
    g.fillStyle = '#0e171d'; g.beginPath(); g.arc(0, -10, 26, 0, 7); g.fill(); g.beginPath(); g.ellipse(0, 52, 48, 34, 0, Math.PI, 0); g.fill();
    g.fillRect(-34, -40, 68, 12); g.beginPath(); g.ellipse(0, -40, 30, 14, 0, Math.PI, 0); g.fill(); g.restore(); // peaked cap
    g.direction = 'rtl'; g.textAlign = 'center'; g.fillStyle = '#fff'; g.font = '700 34px Kufi,sans-serif'; g.fillText('القائد', W / 2, 296);
    g.font = '600 18px Kufi,sans-serif'; g.fillStyle = state === 'ring' ? '#9dffb4' : '#cfe6ff'; g.fillText(state === 'ring' ? 'مكالمة واردة…' : `00:${String(secs).padStart(2, '0')}`, W / 2, 332); g.direction = 'ltr';
    if (state === 'ring') { g.fillStyle = '#e0362b'; g.beginPath(); g.arc(W * 0.27, 440, 30, 0, 7); g.fill(); g.fillStyle = '#2bbf55'; g.beginPath(); g.arc(W * 0.73, 440, 30 + (flash ? 4 : 0), 0, 7); g.fill(); }
    else { g.fillStyle = '#e0362b'; g.beginPath(); g.arc(W / 2, 440, 30, 0, 7); g.fill(); }
    tex.needsUpdate = true;
  };
  draw('ring', 0, true); return { tex, draw };
}

export class NightM4 {
  constructor(o) {
    Object.assign(this, o); // scene, cam, kit, renderer, player, robot, ai, fl, cctv, pipes, viewModel, env, G, $, say, nav, clockText, gameResult, quality
    this.fires = new Fires(this.scene);
    this.stamina = 1; this.sprintOn = false; this.sprintKey = false; this.exhausted = false; this.heat = 0;
    this.bullets = 5; this.hits = 0; this.slowUntil = -1; this.immune = false; this.armed = false; this.shotCd = 0; this.kick = 0; this.shake = 0;
    this.stage = 'pre'; this.phoneT = -1; this.doorK = 0; this.doorOpen = false; this.nextCollapse = 0; this.lastShotAt = -1;
    // ---- roll-up exit door
    this.door = this.kit.solo('corr', 0.2, 10, 7.6, 83.72, 5, 28, 3); this.door.name = 'exitDoor'; this.scene.add(this.door);
    this.occluders && this.occluders.push(this.door);
    // outside backdrop seen through the door: snowy night + cold moonlight spill
    const out = new THREE.Group(); out.visible = false; this.scene.add(out); this.outside = out;
    const bc = document.createElement('canvas'); bc.width = 512; bc.height = 512; const bg = bc.getContext('2d');
    const sky = bg.createLinearGradient(0, 0, 0, 512); sky.addColorStop(0, '#0b1426'); sky.addColorStop(0.55, '#1c2a44'); sky.addColorStop(0.62, '#b9c6da'); sky.addColorStop(1, '#8f9cb2'); bg.fillStyle = sky; bg.fillRect(0, 0, 512, 512);
    let sd = 5; const r = () => (sd = (sd * 16807) % 2147483647) / 2147483647;
    for (let i = 0; i < 34; i++) { const x = r() * 512, h = 120 + r() * 160, w = 26 + r() * 30, b = 318; bg.fillStyle = `rgb(${12 + r() * 10},${20 + r() * 12},${26 + r() * 12})`; bg.beginPath(); bg.moveTo(x, b - h); bg.lineTo(x - w, b); bg.lineTo(x + w, b); bg.fill(); }
    for (let i = 0; i < 300; i++) { bg.fillStyle = `rgba(230,240,255,${0.3 + r() * 0.5})`; bg.fillRect(r() * 512, r() * 512, 1.5, 1.5); }
    const back = new THREE.Mesh(new THREE.PlaneGeometry(14, 14), new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(bc), fog: false })); back.material.map.colorSpace = THREE.SRGBColorSpace;
    back.position.set(88, 5, 28); back.rotation.y = -Math.PI / 2; out.add(back);
    const snowFloor = new THREE.Mesh(new THREE.PlaneGeometry(5, 8), new THREE.MeshStandardMaterial({ color: 0x7d889c, roughness: 0.95 })); snowFloor.rotation.x = -Math.PI / 2; snowFloor.position.set(86.4, 0.02, 28); out.add(snowFloor);
    this.moon = new THREE.SpotLight(0xa9c0ff, 0, 40, 0.75, 0.6, 1.2); this.moon.position.set(90, 9, 28); this.moon.target.position.set(70, 0, 28); this.scene.add(this.moon); this.scene.add(this.moon.target);
    // ---- view-model: pistol in the right hand, phone in a mirrored left hand
    const vm = this.viewModel;
    this.pistol = pistolModel(); this.pistol.visible = false;
    if (vm.pivot) { vm.pivot.add(this.pistol); this.pistol.position.set(0.0, 0.012, 0.01); this.pistol.rotation.set(0.03, -0.035, 0); }
    this.flash = flashSprite(); this.pistol.add(this.flash); this.flash.position.copy(this.pistol.muzzle).add(V(0, 0, -0.02)); this.flash.scale.setScalar(0.09);
    this.flashLight = new THREE.PointLight(0xffc070, 0, 14, 1.6); this.scene.add(this.flashLight);
    this.left = new THREE.Group(); this.left.visible = false; vm.group.add(this.left);
    if (vm.model) {
      const lm = vm.model.clone(true); lm.traverse(o => { o.layers.set(1); if (o.name === 'socket_item') o.visible = false; });
      const lp = new THREE.Group(); lp.position.set(-vm.grip.x, vm.grip.y, vm.grip.z); lp.scale.x = -1; lp.add(lm); lm.position.copy(vm.grip).negate(); this.left.add(lp);
    }
    const ps = phoneScreen(); this.phoneScr = ps;
    const phone = new THREE.Group(); const body = new THREE.Mesh(new THREE.BoxGeometry(0.068, 0.138, 0.009), new THREE.MeshStandardMaterial({ color: 0x111215, roughness: 0.4, metalness: 0.6 }));
    const scr = new THREE.Mesh(new THREE.PlaneGeometry(0.062, 0.128), new THREE.MeshBasicMaterial({ map: ps.tex, toneMapped: false })); scr.position.z = 0.0051;
    body.layers.set(1); scr.layers.set(1); phone.add(body, scr); this.phoneGlow = new THREE.PointLight(0x9ad8ff, 0, 0.6, 2); this.phoneGlow.layers.set(1); this.phoneGlow.position.set(0, 0, 0.06); phone.add(this.phoneGlow);
    phone.position.set(-vm.grip.x - 0.005, vm.grip.y + 0.07, vm.grip.z - 0.01); phone.rotation.set(0.32, 0.42, 0.08); this.left.add(phone); this.phone = phone;
    this.ray = new THREE.Raycaster(); this.sparks = this.makeSparks();
    // the robot's own red eye glow spills on its head/chest so it still reads once the flashlight is dead
    this.eyeGlow = new THREE.PointLight(0xff3a22, 0, 7, 1.4); this.eyeGlow.position.set(0, 2.0, -0.8); this.robot.group.add(this.eyeGlow);
    // ---- HUD
    const $ = this.$;
    this.hold($('btnShoot'), v => { if (v) this.shoot(); });
    this.tap($('btnRun'), () => { this.sprintOn = !this.sprintOn; });
    addEventListener('keydown', e => { if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') this.sprintKey = true; if ((e.code === 'Space' || e.code === 'KeyG') && !e.repeat) this.shoot(); });
    addEventListener('keyup', e => { if (e.code === 'ShiftLeft' || e.code === 'ShiftRight') this.sprintKey = false; });
    this.renderer.domElement.addEventListener('mousedown', e => { if (document.pointerLockElement && e.button === 0) this.shoot(); });
  }
  hold(el, on) { if (!el) return; el.addEventListener('pointerdown', e => { e.stopPropagation(); e.preventDefault(); on(true); }); for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) el.addEventListener(ev, e => { e.stopPropagation(); on(false); }); }
  tap(el, fn) { if (!el) return; el.addEventListener('pointerdown', e => { e.stopPropagation(); e.preventDefault(); fn(); }); }
  big(text, ms, cls = '') { const b = this.$('big'); b.textContent = text; b.className = 'ui show ' + cls; clearTimeout(this._bigT); if (ms) this._bigT = setTimeout(() => b.classList.remove('show'), ms); }
  makeSparks() {
    const N = 48, g = new THREE.BufferGeometry(), p = new Float32Array(N * 3).fill(-999); g.setAttribute('position', new THREE.BufferAttribute(p, 3));
    const pts = new THREE.Points(g, new THREE.PointsMaterial({ color: 0xffd090, size: 0.05, blending: THREE.AdditiveBlending, transparent: true, depthWrite: false, toneMapped: false }));
    pts.frustumCulled = false; this.scene.add(pts); return { pts, vel: new Float32Array(N * 3), life: 0, N };
  }
  burst(at, n = 48) { const s = this.sparks, p = s.pts.geometry.attributes.position; for (let i = 0; i < s.N; i++) { p.setXYZ(i, at.x, at.y, at.z); s.vel[i * 3] = (Math.random() - 0.5) * 5; s.vel[i * 3 + 1] = Math.random() * 4; s.vel[i * 3 + 2] = (Math.random() - 0.5) * 5; } p.needsUpdate = true; s.life = 0.6; s.pts.material.opacity = 1; }

  // ---------------- hours ----------------
  onFour() {
    if (this.stage !== 'pre') return; this.stage = 'four'; const G = this.G, $ = this.$; G.fourAM = true;
    // the flashlight dies: a few last flickers, then off for good
    let n = 0; const fl = this.fl; const flick = () => { fl.on = !fl.on; oneShot('tick', 0.4, null, 0.5); if (++n < 7) setTimeout(flick, 90 + Math.random() * 220); else { fl.on = false; G.lightOn = false; G.flDead = true; oneShot('powerDown', 0.35, null, 2.2); } };
    flick();
    $('btnLight').style.display = 'none';
    this.env.amb.color.set(0x3a1a12); this.env.amb.intensity = Math.max(this.env.amb.intensity, 3.2); // dim red emergency lighting
    this.fires.igniteAll(); oneShot('explode', 0.5); this.shake = 0.6;
    this.eyeGlow.intensity = 9.0;
    this.armed = true; this.pistol.visible = true; this.viewModel.showHeld('pistol');
    document.body.classList.add('m4'); this.updateAmmo();
    this.say('اشتعلت النيران! الكشاف انطفأ… عندك مسدس فيه ٥ طلقات فقط', 4600, '');
  }
  onFive() {
    if (this.stage === 'pre') this.onFour();
    if (this.stage !== 'four' && this.stage !== 'immune') return; this.stage = 'five'; const G = this.G; G.fiveAM = true;
    if (!this.immune) this.makeImmune(true);
    this.cctv.shutdown(); oneShot('powerDown', 0.7);
    for (const p of this.pipes.list) if (!p.broken) p.break(G.gameMin);   // every pipe bursts — and is no longer a task
    this.phoneT = 0; this.left.visible = true; this.nextCollapse = 3;
    this.ending = new Ending(this.renderer, this.quality()); this.ending.load(); loadVoice('mus_flight_piano.m4a');
  }
  makeImmune(silentText = false) {
    if (this.immune) return; this.immune = true; this.stage = this.stage === 'four' ? 'immune' : this.stage;
    const r = this.robot; this.slowUntil = -1; r.speedMult = 1;
    oneShot('roar2am', 1.0, r.group, 0.85, 80); setTimeout(() => { oneShot('explode', 1.0); this.shake = 1.2; this.$('flashW').style.opacity = 0.55; setTimeout(() => this.$('flashW').style.opacity = 0, 140);
      const x = r.pos.x + 2, z = r.pos.z + 1.5; this.fires.setSpot(5, x, z, 2.0); this.fires.ignite(5, 0.6); this.burst(V(x, 1.5, z)); }, 900);
    setTimeout(() => this.big(TXT_UGH, 2500, 'ugh'), 1500);
    this.G.immuneAt = this.G.gameMin;
  }
  quality() { try { return localStorage.getItem('nochi_quality') || 'high'; } catch (e) { return 'high'; } }
  updateAmmo() { const $ = this.$; $('ammo').textContent = '●'.repeat(this.bullets) + '○'.repeat(5 - this.bullets); $('btnShoot').querySelector('.n').textContent = String(this.bullets); }

  // ---------------- pistol ----------------
  shoot() {
    if (!this.armed || this.G.over || this.G.paused || this.cctv.mode === 'on' || this.shotCd > 0) return;
    if (this.bullets <= 0) { oneShot('dry', 0.7); this.shotCd = 0.25; return; }
    this.bullets--; this.shotCd = 0.4; this.kick = 1; this.updateAmmo(); this.lastShotAt = this.G.gameMin;
    oneShot('pistol', 1.0); this.flash.visible = true; this.flash.material.rotation = Math.random() * 6; this.flashT = 0.06;
    this.flashLight.position.copy(this.cam.position).add(this.cam.getWorldDirection(V()).multiplyScalar(1.6)); this.flashLight.intensity = 14;
    if (this.ai.state !== 'absent') this.ai.hear(this.player.pos, 2.0);
    // hit test: vertical capsule around the robot, then the world blocks it
    const o = this.cam.position.clone(), d = this.cam.getWorldDirection(V()), r = this.robot; let hitT = -1;
    if (r.group.visible) for (let t = 0.5; t < 40; t += 0.2) { const px = o.x + d.x * t, py = o.y + d.y * t, pz = o.z + d.z * t; if (Math.hypot(px - r.pos.x, pz - r.pos.z) < 0.55 && py > r.pos.y + 0.3 && py < r.pos.y + 2.75) { hitT = t; break; } }
    this.ray.set(o, d); this.ray.far = hitT > 0 ? hitT : 40; const wall = this.ray.intersectObjects(this.occluders || [], false)[0];
    if (hitT > 0 && !wall) {
      const at = o.clone().addScaledVector(d, hitT); this.burst(at); oneShot('ricochet', 0.8, r.group, 1.0, 40); this.hits++;
      if (this.immune) { this.big(TXT_UGH, 2500, 'ugh'); }
      else { this.slowUntil = this.G.gameMin + SLOW_GAME_MIN; r.speedMult = 0.4; this.G.lastHit = this.G.gameMin; }
    } else if (wall) { this.burst(wall.point, 16); }
    if (this.bullets === 0 && !this.immune) this.immuneDue = this.G.gameMin + 2; // the robot "adapts" two game minutes after the last round
  }

  // ---------------- door / chase / escape ----------------
  openDoor() {
    if (this.doorOpen) return; this.doorOpen = true; this.stage = 'door'; const G = this.G; G.gameMin = DOOR_MIN; G.frozen = true;
    // real silence: every loop and the robot go quiet; the piano starts a few seconds later
    if (audio.ready) { for (const s of audio.sources) { try { s.setVolume(0); } catch (e) { } } }
    for (const s of this.fires.spots) if (s.snd) { s.snd.setVolume(0); s.snd = null; }
    this.robot.silent = true; this.silentSince = performance.now();
    setTimeout(() => { if (!this.G.over || this.endingActive) this.music = playBuf('mus_flight_piano.m4a', 0.8, 0, { loop: true }); }, 3800);
    this.outside.visible = true;
    // the robot always knows where the player is now
    const ai = this.ai, p = this.player.pos;
    if (ai.state === 'absent' || Math.hypot(this.robot.pos.x - p.x, this.robot.pos.z - p.z) < 18) {
      let best = null, bd = -1; for (const n of this.nav.nodes) { const d = Math.hypot(n.x - p.x, n.z - p.z), de = Math.hypot(n.x - 84, n.z - 28); if (d > 24 && d < 40 && (n.h ?? 0) < 1 && de > bd) { bd = de; best = n; } }
      if (best) ai.spawn(best.x, best.z, 0);
    }
    ai.hunt = true; ai.huntSpeed = 2.55; ai.state = 'chase'; ai.timer = 0; this.robot.play('run', 0.2); ai.goTo(p.x, p.z);
    this.say('الباب الكبير انفتح! اركض للمخرج', 3500, '');
  }
  startEnding() {
    if (this.endingActive) return; this.endingActive = true; this.stage = 'ending'; const G = this.G, $ = this.$; G.over = true; G.endingScene = this;
    document.body.classList.add('cine', 'ending'); $('fade').style.transition = 'opacity 0.9s'; $('fade').style.background = '#dfe8f5'; $('fade').style.opacity = 1;
    for (const s of audio.sources) { try { s.setVolume(0); } catch (e) { } }
    this.robot.hide && this.robot.hide();
    if (!this.music) this.music = playBuf('mus_flight_piano.m4a', 0.8, 0, { loop: true });
    const go = () => { this.ending.start(); this.endT = 0; setTimeout(() => { $('fade').style.opacity = 0; }, 150); };
    if (!this.ending) { this.ending = new Ending(this.renderer, this.quality()); this.ending.load().then(go); } else go();
  }
  updateEnding(dt) {
    if (!this.ending || this.endT === undefined) return;
    this.endT += dt; this.ending.update(dt);
    const T = this.ending.T_TEXT || 13.2;
    if (!this.textShown && this.endT > T) { this.textShown = true; this.big(TXT_END, 0, 'end'); }
    if (this.textShown && !this.textHidden && this.endT > T + 5.4) { this.textHidden = true; this.$('big').classList.remove('show'); }
    if (!this.won && this.endT > T + 5.8) { this.won = true; this.ending.stopAudio(); this.gameResult('win', this.clockText()); }
  }

  // ---------------- per frame (gameplay) ----------------
  update(dt) {
    const G = this.G, $ = this.$, p = this.player;
    this.shotCd = Math.max(0, this.shotCd - dt);
    // sprint + stamina (from 4 AM)
    const moving = p.stats.speed > 0.4, want = (this.sprintOn || this.sprintKey) && G.fourAM;
    const running = want && moving && !this.exhausted && this.stamina > 0;
    if (running) this.stamina = Math.max(0, this.stamina - dt / 6.5); else this.stamina = Math.min(1, this.stamina + dt / (moving ? 11 : 7));
    if (this.stamina <= 0) { this.exhausted = true; this.sprintOn = false; }
    if (this.exhausted && this.stamina > 0.35) this.exhausted = false;
    if (!moving && this.sprintOn && p.stats.speed < 0.05 && (this.idleT = (this.idleT || 0) + dt) > 1.2) { this.sprintOn = false; this.idleT = 0; } else if (moving) this.idleT = 0;
    p.runMult = running ? 1.8 : 1;
    // fires
    this.heat = this.fires.active ? this.fires.update(dt, p) : 0;
    if (this.heat > 0.45) this.stamina = Math.max(0, this.stamina - dt * 0.3 * this.heat);
    $('heat').style.opacity = String(Math.min(0.85, this.heat * 0.9));
    if (G.fourAM) { const bar = $('stamFill'); bar.style.width = (this.stamina * 100).toFixed(1) + '%'; bar.classList.toggle('low', this.exhausted || this.stamina < 0.25); $('btnRun').classList.toggle('on', running || this.sprintOn); }
    // pistol slow / immunity schedule
    if (this.slowUntil > 0 && G.gameMin > this.slowUntil) { this.slowUntil = -1; this.robot.speedMult = 1; }
    if (G.fourAM && !this.immune && (G.gameMin >= IMMUNE_MIN || (this.immuneDue && G.gameMin >= this.immuneDue))) this.makeImmune();
    // recoil / muzzle flash / sparks
    this.kick = Math.max(0, this.kick - dt * 7); if (this.viewModel.pivot && this.armed) { this.pistol.rotation.x = 0.03 + this.kick * 0.32; this.pistol.position.z = 0.01 + this.kick * 0.03; }
    if (this.flashT > 0) { this.flashT -= dt; if (this.flashT <= 0) { this.flash.visible = false; this.flashLight.intensity = 0; } }
    if (this.kick > 0) { p.pitch += this.kick * dt * 0.6; }
    const s = this.sparks; if (s.life > 0) { s.life -= dt; const a = s.pts.geometry.attributes.position; for (let i = 0; i < s.N; i++) { s.vel[i * 3 + 1] -= 9.8 * dt; a.setXYZ(i, a.getX(i) + s.vel[i * 3] * dt, a.getY(i) + s.vel[i * 3 + 1] * dt, a.getZ(i) + s.vel[i * 3 + 2] * dt); } a.needsUpdate = true; s.pts.material.opacity = Math.max(0, s.life / 0.6); }
    // camera shake (explosions / collapse)
    if (this.shake > 0) { this.shake = Math.max(0, this.shake - dt); const k = this.shake * 0.02; this.cam.position.x += (Math.random() - 0.5) * k; this.cam.position.y += (Math.random() - 0.5) * k; }
    // 5 AM: phone call in the left hand (ring 2.6 s + 9.8 s call), collapse rumbles, exit on the minimap
    if (this.phoneT >= 0) {
      this.phoneT += dt; const t = this.phoneT, ring = t < 2.6, flash = ring && (t * 4 % 1) < 0.5;
      if (((t * 4) | 0) !== this._phF) { this._phF = (t * 4) | 0; this.phoneScr.draw(ring ? 'ring' : 'call', Math.floor(Math.max(0, t - 2.6)), flash); }
      this.phoneGlow.intensity = ring ? (flash ? 0.25 : 0.08) : 0.1;
      const lift = Math.min(1, t / 0.5) * (t > 12.9 ? Math.max(0, 1 - (t - 12.9) / 0.5) : 1); this.left.position.set(0, -0.12 * (1 - lift), 0);
      if (t > 13.5) { this.phoneT = -1; this.left.visible = false; }
    }
    if (G.fiveAM && !this.doorOpen) { this.nextCollapse -= dt; if (this.nextCollapse <= 0) { this.nextCollapse = 9 + Math.random() * 9; oneShot('collapse', 0.55 + Math.random() * 0.3, null, 0.8 + Math.random() * 0.4); this.shake = 0.8; } }
    if (G.fiveAM && !this.doorOpen && G.gameMin >= DOOR_MIN) this.openDoor();
    if (this.doorOpen) {
      this.doorK = Math.min(1, this.doorK + dt / 6); const e = this.doorK * this.doorK * (3 - 2 * this.doorK); this.door.position.y = e * 9.6;
      this.moon.intensity = e * 22;
      if (this.doorK > 0.45 && p.pos.x > 81.4 && p.pos.z > 24.3 && p.pos.z < 31.7) this.startEnding();
    }
    return { exit: G.fiveAM, fires: this.fires.spots };
  }
}
