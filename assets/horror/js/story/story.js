// M3 story director: intro mess hall (jokes → Shamil's greeting + hug → the myth), alarms + lights out + megaphone,
// security room (CCTV fight, shotgun, the closet hero moment, farewell) → gameplay at 1:00 AM.
// Every scene is a pure function of its local time t (seekable / frame-steppable); audio + one-shots fire on crossing.
import * as THREE from 'three';
import { Human, loadHumanShared, lipsFor } from '../actors/human.js';
import { buildStoryProps } from './storyProps.js';
import { loadVoice, playBuf, audio } from '../core/audio.js';
import { UPPER } from '../world/factoryLayout.js';

const F = UPPER;
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const cl = x => Math.max(0, Math.min(1, x));
const sm = x => { x = cl(x); return x * x * (3 - 2 * x); };
const ramp = (t, a, b) => sm((t - a) / (b - a));
const env = (t, a, b, fi = 0.35, fo = 0.6) => Math.min(ramp(t, a, a + fi), 1 - ramp(t, b - fo, b));
const lerpV = (a, b, k, out = new THREE.Vector3()) => out.copy(a).lerp(b, k);
// keyframed vectors [[t, Vector3], ...] with smoothstep easing between keys
function keysV(keys, t, out = new THREE.Vector3()) {
  if (t <= keys[0][0]) return out.copy(keys[0][1]);
  for (let i = 0; i < keys.length - 1; i++) if (t < keys[i + 1][0]) return lerpV(keys[i][1], keys[i + 1][1], sm((t - keys[i][0]) / (keys[i + 1][0] - keys[i][0])), out);
  return out.copy(keys[keys.length - 1][1]);
}
function keysN(keys, t) {
  if (t <= keys[0][0]) return keys[0][1];
  for (let i = 0; i < keys.length - 1; i++) if (t < keys[i + 1][0]) return keys[i][1] + (keys[i + 1][1] - keys[i][1]) * sm((t - keys[i][0]) / (keys[i + 1][0] - keys[i][0]));
  return keys[keys.length - 1][1];
}
// walk along a polyline at speed v starting at t0 → {pos, yaw, moving}
function pathAt(pts, t0, v, t) {
  let d = Math.max(0, (t - t0) * v);
  for (let i = 0; i < pts.length - 1; i++) {
    const a = pts[i], b = pts[i + 1], L = Math.hypot(b[0] - a[0], b[1] - a[1]);
    if (d <= L) { const k = d / L; return { x: a[0] + (b[0] - a[0]) * k, z: a[1] + (b[1] - a[1]) * k, yaw: Math.atan2(b[0] - a[0], b[1] - a[1]), moving: t >= t0 }; }
    d -= L;
  }
  const a = pts[pts.length - 2], b = pts[pts.length - 1];
  return { x: b[0], z: b[1], yaw: Math.atan2(b[0] - a[0], b[1] - a[1]), moving: false };
}
const pathLen = pts => pts.slice(1).reduce((s, b, i) => s + Math.hypot(b[0] - pts[i][0], b[1] - pts[i][1]), 0);
const hash = n => { const s = Math.sin(n * 91.37 + 12.1) * 43758.5453; return s - Math.floor(s); };

const NAMES = ['petrovich', 'grisha', 'misha', 'sanych', 'lyosha', 'shamil'];
const WORKERS = NAMES.slice(0, 5);
// mess hall seating (table x 12.5, benches x 11.45 / 13.55, seat 0.485 m)
const ACX = 11.78, NRX = 13.22, SEAT_Y = 0.0;
const SEATS = { petrovich: [ACX, 25.25, Math.PI / 2], grisha: [ACX, 26.4, Math.PI / 2], sanych: [ACX, 27.55, Math.PI / 2], misha: [ACX, 28.75, Math.PI / 2],
  lyosha: [NRX, 25.7, -Math.PI / 2], shamil: [NRX, 30.45, -Math.PI / 2] };
const SH_MYTH_SEAT = [NRX, 28.3, -Math.PI / 2];
const EYE_SIT = V(13.42, 1.24, 27.0);
const ADDR = { J1_1: 'petrovich', J1_2: 'grisha', J2_1: 'sanych', J2_2: 'lyosha', J3_1: 'sanych', J3_2: 'misha', J4_1: 'misha', J4_2: 'grisha', J4_3: 'misha', J5_1: 'lyosha', J5_2: 'petrovich', J5_3: 'lyosha' };
const LAUGH_K = { misha: 1.0, grisha: 0.85, petrovich: 0.8, lyosha: 0.7, sanych: 0.45, shamil: 0.9 };
// script cue -> body/face layer and how long it lasts
const CUE = {
  grin: ['grin', 2.2], laugh: ['laugh', 2.0], laugh_short: ['laugh', 0.9], laugh_big: ['laugh', 1.6], lean_in: ['leanIn', 2.6], brow_low: ['angry', 2.2], brow_raise: ['surprised', 1.2],
  hands_wide: ['armsOpen', 1.6], shout: ['surprised', 0.8], whisper: ['whisper', 3.0], talk: ['gesture', 3], point_eye: ['pointEye', 1.6], shrug: ['shrug', 1.6], arms_open: ['armsOpen', 2.6],
  fist_desk: ['fist', 0.8], slam_table: ['fist', 0.9], wave_follow: ['wave', 1.6], flashlight_up: ['torchUp', 3.0],
};

export class Story {
  constructor(ctx) { Object.assign(this, ctx); this.active = false; this.cur = null; this.t = 0; this.fired = new Set(); this.playing = []; this.subText = ''; this.fadeV = 0; this.keyed = {}; }
  async load() {
    await loadHumanShared();
    this.script = await fetch('voice/script.json').then(r => r.json());
    this.L = Object.fromEntries(this.script.lines.map(l => [l.id, l]));
    this.chars = this.script.characters;
    const hs = await Promise.all(NAMES.map(n => Human.create(n, this.scene)));
    this.H = Object.fromEntries(NAMES.map((n, i) => [n, hs[i]]));
    this.P = buildStoryProps(this.scene);
    // warm practical pendant lamps over the table (intro only)
    this.lamps = [21.5, 28, 34.5].map((z, i) => { const l = i === 1 ? new THREE.SpotLight(0xffc996, 0, 10, 1.05, 0.7, 1.4) : new THREE.PointLight(0xffbe88, 0, 9, 1.5);
      l.position.set(12.5, 3.95, z); if (l.isSpotLight) { l.target.position.set(12.5, 0, z); this.scene.add(l.target); l.castShadow = true; l.shadow.mapSize.set(1024, 1024); l.shadow.bias = -0.0005; l.shadow.camera.near = 0.3; } this.scene.add(l); return l; });
    this.lampBulbs = [21, 28, 35].map(z => { const m = new THREE.Mesh(new THREE.SphereGeometry(0.06, 10, 8), new THREE.MeshBasicMaterial({ color: 0x000000 })); m.position.set(12.5, 3.98, z); this.scene.add(m); return m; });
    this.fill = new THREE.PointLight(0xff9a58, 0, 6, 1.6); this.scene.add(this.fill);
    this.heroKey = new THREE.SpotLight(0xffc58a, 0, 5, 0.6, 0.6, 1.4); this.scene.add(this.heroKey, this.heroKey.target);
    this.heroRim = new THREE.PointLight(0xd8e2ff, 0, 3.5, 1.6); this.scene.add(this.heroRim);
    this.fightLight = new THREE.PointLight(0xfff0d0, 0, 16, 1.4); this.fightLight.position.set(38.5, 3.2, 33.5); this.scene.add(this.fightLight);
    this.red = new THREE.PointLight(0xff2010, 0, 16, 1.4); this.red.position.set(10, 5.2, 30); this.scene.add(this.red);   // soft warm face fill that rides with the camera in close-ups
    // spoons for eating
    this.spoons = {};
    for (const n of NAMES) { const g = new THREE.Group(); const m = new THREE.MeshStandardMaterial({ color: 0x9a9890, metalness: 0.8, roughness: 0.35 });
      const h = new THREE.Mesh(new THREE.BoxGeometry(0.008, 0.004, 0.13), m); h.position.z = 0.05; g.add(h); const b = new THREE.Mesh(new THREE.SphereGeometry(0.018, 8, 6), m); b.scale.set(1, 0.35, 1.4); b.position.z = 0.125; g.add(b);
      this.spoons[n] = this.H[n].attach(g, 'hand_r', [-0.02, 0.07, 0.02], [0.3, 0, 1.4]); }
    this.shotgunHand = new THREE.Group(); this.H.shamil.attach(this.shotgunHand, 'hand_r', [0, 0, 0], [0, 0, 0]);
    this.torchHand = new THREE.Group(); this.H.shamil.attach(this.torchHand, 'hand_r', [0, 0, 0], [0, 0, 0]);
    this.buildScenes();
    this.hideAll();
  }
  hideAll() { for (const n of NAMES) this.H[n].root.visible = false; this.lamps.forEach(l => l.intensity = 0); }
  // ---------- control ----------
  start(name = 'mess', t = 0) {
    this.active = true; document.body.classList.add('cine'); this.fl.on = false; if (this.viewModel) this.viewModel.group.visible = false;
    this.enter(name, t);
  }
  enter(name, t = 0) {
    this.stopAudio(); this.cur = this.S[name]; this.name = name; this.t = t; this.fired.clear();
    for (const e of this.cur.events || []) if (e.t < t - 0.05) this.fired.add(e);
    for (const n of NAMES) this.H[n].root.visible = (this.cur.cast || NAMES).includes(n);
    this.cur.enter && this.cur.enter();
    this.preload(this.cur); const nx = this.S[this.cur.next]; if (nx) this.preload(nx);
    this.evaluate(t);
  }
  preload(sc) { if (!audio.ready) return; for (const e of sc.events || []) if (e.file) loadVoice(e.file); }
  skip() { if (!this.active) return; const nx = this.cur.next; if (nx) this.enter(nx, 0); else this.finish(); }
  finish() {
    if (this.post) this.post.exposure = 1.4;
    this.stopAudio(); this.active = false; document.body.classList.remove('cine'); this.red.intensity = 0; this.fill.intensity = 0; this.heroKey.intensity = 0; this.heroRim.intensity = 0; this.fightLight.intensity = 0; if (this.cam01) { const fc = this.cctv.feeds[0].cam; fc.position.copy(this.cam01.p); fc.quaternion.copy(this.cam01.q); fc.updateMatrixWorld(); } document.getElementById('sub').classList.remove('small');
    if (this.saveFluoro) this.fluoro.list.forEach((f, i) => f.kind = this.saveFluoro[i]); this.setSub(''); this.fade(0);
    for (const n of NAMES) this.H[n].root.visible = false; this.lamps.forEach(l => l.intensity = 0); this.P.bulb(0);
    if (this.cctv.mode === 'on') this.cctv.close();
    this.cur && this.cur.exit && this.cur.exit();
    if (this.viewModel) this.viewModel.group.visible = true;
    this.onDone && this.onDone();
  }
  stopAudio() { for (const s of this.playing) { try { if (s.isPlaying) s.stop(); } catch (e) { } } this.playing = []; }
  update(dt) {
    if (!this.active) return;
    const t0 = this.t; this.t += dt; const t = this.t;
    for (const e of this.cur.events || []) if (!this.fired.has(e) && e.t <= t) {
      this.fired.add(e); if (t - e.t > 1.0 && !e.file) continue;
      if (e.file) { const go = () => { const s = playBuf(e.file, e.vol ?? 1, this.t - e.t, e.opts || {}); if (s) this.playing.push(s); }; loadVoice(e.file).then(go); }
      if (e.sfx) { const s = playBuf(e.sfx, e.vol ?? 1, 0, e.opts || {}); if (s) { this.playing.push(s); if (e.key) this.keyed[e.key] = s; } }
      if (e.fn) e.fn();
    }
    this.evaluate(t);
    if (t >= this.cur.dur) { const nx = this.cur.next; if (nx) this.enter(nx, 0); else this.finish(); }
  }
  evaluate(t) { this.cur.eval(t); for (const n of NAMES) if (this.H[n].root.visible) this.H[n].update(t + (this.cur.tOff || 0)); this.cur.post && this.cur.post(t); }
  // ---------- helpers ----------
  setSub(html) { if (html === this.subText) return; this.subText = html; const e = document.getElementById('sub'); if (html) { e.innerHTML = html; e.classList.add('show'); } else e.classList.remove('show'); }
  subFor(lines, t) {
    let best = null; for (const l of lines) { const d = l.duration || 3; if (t >= l.at && t <= l.at + d + 0.45) best = l; }
    if (!best) return this.setSub('');
    const who = best.speaker === 'rakan' ? 'راكان' : best.speaker === 'commander' ? 'القائد' : (this.chars[best.speaker]?.ar || '');
    this.setSub((who ? `<b>${who}:</b> ` : '') + best.ar);
  }
  fade(v) { if (v === this.fadeV) return; this.fadeV = v; document.getElementById('fade').style.opacity = v.toFixed(3); }
  camAt(pos, look, fov = 60, roll = 0) {
    const c = this.cam; c.position.copy(pos); c.up.set(0, 1, 0); c.lookAt(look); if (roll) c.rotateZ(roll);
    if (Math.abs(c.fov - fov) > 0.01) { c.fov = fov; c.updateProjectionMatrix(); }
  }
  seat(h, s, y = SEAT_Y) { h.place(s[0], y, s[1], s[2]); }
  // body/face layers driven by a line's cues
  cueLayers(h, line, at, t, fx) {
    for (const c of line.cues || []) {
      const m = CUE[c.cue]; if (!m) continue; const s = at + c.t, d = m[1];
      const w = env(t, s, s + d, 0.25, 0.5); if (w <= 0) continue;
      fx[m[0]] = Math.max(fx[m[0]] || 0, w);
      if (c.cue === 'fist_desk' || c.cue === 'slam_table') h.fistT = s + 0.35;
    }
  }
  lineAt(lines, t, pad = 0.25) { let b = null; for (const l of lines) if (t >= l.at - 0.15 && t <= l.at + (l.duration || 2) + pad) b = l; return b; }
  buildScenes() {
    const L = this.L, S = this.S = {};
    const mk = (id, at) => Object.assign({}, L[id], { at: at ?? L[id].start });
    // ======================= MESS HALL: jokes, greeting + hug, the myth =======================
    const jokes = ['J1_1', 'J1_2', 'J2_1', 'J2_2', 'J3_1', 'J3_2', 'J4_1', 'J4_2', 'J4_3', 'J5_1', 'J5_2', 'J5_3'].map(id => mk(id));
    const laughs = jokes.filter(l => l.laugh_after).map(l => ({ at: l.laugh_after.start, dur: l.laugh_after.duration, file: l.laugh_after.audio, id: l.id }));
    const greet = ['SH_GREET_1', 'SH_GREET_2', 'RK_GREET', 'RK_ASK_MYTH'].map(id => mk(id));
    const myth = ['SH_MYTH_1', 'SH_MYTH_2', 'SH_MYTH_3', 'SH_MYTH_4', 'SH_MYTH_5', 'SH_MYTH_6'].map(id => mk(id));
    const all = [...jokes, ...greet, ...myth];
    const talkOf = n => all.filter(l => l.speaker === n && l.audio).map(l => ({ cues: lipsFor(l.audio.replace('.m4a', '')), t0: l.at }));
    const T_GREET = L.SH_GREET_1.start, T_HUG = L.SH_GREET_2.start, T_MYTH = myth[0].at, T_END = myth[5].at + myth[5].duration + 1.4;
    const ev = [...all.filter(l => l.audio).map(l => ({ t: l.at, file: l.audio })), ...laughs.map(l => ({ t: l.at, file: l.file, vol: 0.9 })),
      { t: L.AMB_BABBLE.start, file: L.AMB_BABBLE.audio, vol: 0.22, opts: { loop: true } }];
    for (const l of laughs) for (const k of [0.75, 1.5, 2.4]) ev.push({ t: l.at + k, sfx: 'slap', vol: 0.5 });
    ev.push({ t: myth[4].at + 2.27 + 0.35, sfx: 'slap', vol: 1.0 }, { t: myth[4].at + 2.27 + 0.36, sfx: 'thump', vol: 0.6 });
    const H = this.H, me = this;
    const segsFor = {};
    for (const n of WORKERS) {
      const base = ['sit_idle', 'sit_idle2', 'sit_idle3'][NAMES.indexOf(n) % 3], segs = [{ t: -1, clip: base, off: hash(n.length) * 2 }];
      for (const l of jokes.filter(l => l.speaker === n)) { segs.push({ t: l.at - 0.25, clip: 'sit_talk', off: 0.4 }); segs.push({ t: l.at + l.duration + 0.2, clip: base, fade: 0.6 }); }
      segsFor[n] = segs;
    }
    const shSegs = [{ t: -1, clip: 'sit_idle2', off: 0.7 }, { t: T_GREET - 0.05, clip: 'stand_up', loop: false, fade: 0.25 }, { t: T_GREET + 0.95, clip: 'walk', fade: 0.3 },
      { t: T_GREET + 2.95, clip: 'idle', fade: 0.4 }, { t: T_HUG - 0.2, clip: 'idle', fade: 0.3 }, { t: T_MYTH - 1.2, clip: 'sit_idle2', fade: 0 }];
    for (const l of myth) { shSegs.push({ t: l.at - 0.2, clip: 'sit_talk' }); shSegs.push({ t: l.at + l.duration + 0.1, clip: 'sit_idle2', fade: 0.5 }); }
    const shPath = [[NRX + 0.55, 30.35], [14.15, 29.9], [14.12, 28.0]];
    const eyeStand = V(13.95, 1.71, 27.05);
    const shots = [
      [0, 'wide'], [1.6, 'fp'], [jokes[1].at - 0.1, 'cu', 'petrovich'], [laughs[0].at + 0.2, 'wide2'], [laughs[0].at + 2.8, 'fp'],
      [jokes[3].at - 0.1, 'cu', 'sanych'], [laughs[1].at + 0.2, 'wide2'], [laughs[1].at + 2.6, 'fp'], [jokes[4].at - 0.1, 'cu', 'misha'], [jokes[5].at - 0.1, 'fp'],
      [laughs[2].at + 0.2, 'wide2'], [laughs[2].at + 2.6, 'fp'], [jokes[8].at - 0.1, 'cu', 'grisha'], [laughs[3].at + 0.2, 'wide2'], [laughs[3].at + 2.8, 'fp'],
      [jokes[11].at - 0.1, 'cu', 'petrovich'], [laughs[4].at + 0.2, 'wide2'], [laughs[4].at + 3.4, 'fp'],
      [T_GREET - 1.2, 'fp'], [T_MYTH - 0.6, 'fp'], [myth[1].at - 0.1, 'cu', 'shamil'], [myth[2].at - 0.1, 'fp'], [myth[3].at + 4.6, 'cu', 'shamil'], [myth[4].at - 0.1, 'fp'],
      [myth[5].at + 4.0, 'cu', 'shamil'], [myth[5].at + 7.6, 'fp'],
    ];
    this.messInfo = { jokes, laughs, myth, T_GREET, T_HUG, T_MYTH };
    S.mess = {
      dur: T_END, next: 'alarms', events: ev, skippable: true,
      enter() {
        me.lamps.forEach((l, i) => l.intensity = i === 1 ? 26 : 7); me.lampBulbs.forEach(b => b.material.color.setRGB(3, 2.2, 1.3));
        me.saveFluoro = me.fluoro.list.map(f => f.kind);
        for (const n of WORKERS) { const h = H[n]; me.seat(h, SEATS[n]); h.talk = talkOf(n); h.slapTimes = laughs.flatMap(l => [0.75, 1.5, 2.4].map(k => l.at + k + hash(n.length + l.at) * 0.1)); me.spoons[n].visible = true; }
        H.shamil.talk = talkOf('shamil'); me.spoons.shamil.visible = true; me.shotgunHand.clear(); me.torchHand.clear();
        H.shamil.patTimes = [T_HUG + 1.6, T_HUG + 2.1, T_HUG + 2.6];
        me.P.rackPose(); me.P.setDoor(0); me.P.bulb(0);
      },
      eval(t) {
        const line = me.lineAt(jokes, t), laughW = n => laughs.reduce((w, l) => Math.max(w, env(t, l.at + 0.12 * (NAMES.indexOf(n) % 3), l.at + l.dur, 0.35, 1.3)), 0) * (LAUGH_K[n] || 0.6);
        const myLine = me.lineAt([...myth, ...greet.slice(0, 2)], t);
        const shHead = H.shamil.headPos(), camPos = me.cam.position;
        // ---- workers
        for (const n of WORKERS) {
          const h = H[n]; h.evalClips(segsFor[n], t); const fx = h.fx = { sway: 0 }; h.face = {};
          const talking = line && line.speaker === n && t < line.at + line.duration;
          fx.gesture = talking ? 0.55 * env(t, line.at, line.at + line.duration, 0.4, 0.5) : 0;
          fx.laugh = laughW(n); fx.slap = n === 'misha' || n === 'grisha' ? fx.laugh : 0;
          // eating between lines (spoon up to the mouth every ~6 s)
          const per = 6 + hash(n.length * 7) * 3, ph = ((t + hash(n.length) * per) % per) / per;
          fx.eat = (talking || fx.laugh > 0.05 || t > T_GREET) ? 0 : (ph < 0.25 ? Math.sin(ph / 0.25 * Math.PI) : 0);
          // look: speaker -> addressee, listeners -> speaker; during the greeting/myth -> Shamil
          let tg = null;
          if (t > T_GREET - 0.5 && t < T_END) tg = shHead;
          else if (line) { const who = line.speaker === n ? (ADDR[line.id] || 'sanych') : line.speaker; tg = who === n ? null : (who === 'rakan' ? camPos : H[who].headPos()); }
          if (myLine && myLine.speaker === 'shamil' && t > T_MYTH) tg = shHead;
          h.look = tg || V(h.root.position.x + (h.root.position.x < 12.5 ? 0.6 : -0.6), 0.85, h.root.position.z); h.lookW = 1;
          if (myLine && t > T_MYTH) for (const c of myLine.cues || []) if (c.cue === 'slam_table' || c.cue === 'shout') { const w = env(t, myLine.at + c.t, myLine.at + c.t + 1.2, 0.12, 0.6); if (w > 0) { h.face.wide = w; h.face.browUp = w; } }
          if (t > myth[5].at && t < myth[5].at + 4) fx.laugh = Math.max(fx.laugh, 0.6 * env(t, myth[5].at + 0.3, myth[5].at + 4, 0.4, 1.2) * (LAUGH_K[n] || 0.5));
        }
        // ---- Shamil
        const sh = H.shamil, fx = sh.fx = { sway: 0 }; sh.face = {}; sh.reach = []; sh.evalClips(shSegs, t);
        if (t < T_GREET) { me.seat(sh, SEATS.shamil); fx.laugh = laughW('shamil'); const l = line; sh.look = l ? (l.speaker === 'rakan' ? camPos : H[l.speaker].headPos()) : null;
          const per = 7.3, ph = (t % per) / per; fx.eat = (fx.laugh > 0.05 || ph > 0.25) ? 0 : Math.sin(ph / 0.25 * Math.PI); me.spoons.shamil.visible = true; }
        else if (t < T_MYTH - 1.2) {
          me.spoons.shamil.visible = false; me.spoons.misha.visible = me.spoons.misha.visible;
          const tw = T_GREET + 0.95; let x = SEATS.shamil[0], z = SEATS.shamil[1], yaw = SEATS.shamil[2];
          if (t >= tw) { const p = pathAt(shPath, tw, 1.0, t); x = p.x; z = p.z; yaw = p.yaw; } else { const k = sm((t - T_GREET) / 0.95); x += 0.35 * k; }
          // turn to face the player when he arrives; hug: step in
          if (t > tw + 1.9) yaw = Math.PI;
          const hugIn = env(t, T_HUG, T_HUG + 3.0, 0.5, 0.45);
          z -= 0.3 * hugIn; x -= 0.1 * hugIn;
          sh.place(x, 0, z, yaw); sh.fx.sway = 0.6;
          me.cueLayers(sh, L.SH_GREET_1, T_GREET, t, fx); me.cueLayers(sh, L.SH_GREET_2, T_HUG, t, fx);
          fx.hug = hugIn; if (hugIn > 0) fx.armsOpen = 0; fx.grin = Math.max(fx.grin || 0, t > T_GREET + 0.35 ? 0.8 : 0);
          if (t > T_HUG + 3.1) { fx.grin = 1; fx.nod = env(t, L.RK_GREET.start, L.RK_GREET.start + 2.4, 0.3, 0.5) * 0.7; fx.gesture = env(t, L.RK_GREET.start + 2.0, T_MYTH - 1.3, 0.4, 0.4) * 0.3; }
          sh.look = camPos.clone(); sh.lookW = hugIn > 0.5 ? 0.2 : 1;
        } else {
          me.seat(sh, SH_MYTH_SEAT); me.spoons.shamil.visible = false;
          for (const l of myth) me.cueLayers(sh, l, l.at, t, fx);
          const ml = me.lineAt(myth, t, 0.1); fx.gesture = ml ? 0.6 * env(t, ml.at, ml.at + ml.duration, 0.4, 0.4) : 0;
          fx.turnTo = 1; sh.look = camPos.clone();
          // point at his own eye / pat Rakan's shoulder
          fx.pointEye = fx.pointEye || 0; sh.patShoulder = env(t, myth[5].at + 8.3, myth[5].at + 9.77 + 0.8, 0.35, 0.5);
          sh.reach = sh.patShoulder > 0 ? [{ arm: 'r', target: camPos.clone().add(V(0.05, -0.28, -0.12)), w: sh.patShoulder * 0.9, bend: 0.15 }] : [];
        }
        // ---- camera
        let shot = shots[0]; for (const s of shots) if (s[0] <= t) shot = s;
        const fp = () => {
          let tg;
          if (t > T_MYTH - 0.6) tg = shHead.clone().add(V(0, -0.05, 0));
          else if (t > T_GREET - 1.2) tg = shHead.clone().add(V(0, -0.04, 0));
          else { const ln = me.lineAt(jokes, t, 1.0); if (ln) { const prev = jokes[jokes.indexOf(ln) - 1]; const a = prev ? H[prev.speaker].headPos() : V(11.8, 1.25, 27); const b = H[ln.speaker].headPos(); tg = lerpV(a, b, sm((t - ln.at + 0.2) / 0.7)); } else tg = V(11.8, 1.15, 27.0); }
          let eye = EYE_SIT.clone();
          if (t > T_GREET + 3.4 && t < T_MYTH - 0.9) { const k = ramp(t, T_GREET + 3.4, T_GREET + 4.6); eye = lerpV(EYE_SIT, eyeStand, k); const hug = env(t, T_HUG, T_HUG + 3.0, 0.5, 0.45); eye.z += 0.05 * hug; eye.x += 0.2 * hug; eye.y -= 0.02 * hug;
            if (hug > 0) { const cl = sh.worldPos('clavicle_l'); tg = lerpV(tg, cl.clone().add(cl.clone().sub(eye).setY(0).normalize().multiplyScalar(1.5)).add(V(0, 0.05, 0)), hug * 0.85); eye.x += Math.sin(t * 9) * 0.004 * hug; } }
          eye.y += Math.sin(t * 1.3) * 0.004;
          // the myth's table slam shakes the camera
          const sl = myth[4].at + 2.62, d = t - sl; if (d > 0 && d < 0.5) { eye.y += Math.sin(d * 60) * 0.012 * (1 - d / 0.5); }
          me.camAt(eye, tg, 62);
        };
        if (me.post) me.post.exposure = shot[1] === 'wide2' ? 1.8 : 1.4; // the laugh wide is lit only by the far lamp
        if (shot[1] === 'fp') fp();
        else if (shot[1] === 'wide') me.camAt(V(15.2, 2.55, 33.6), V(12.0, 0.95, 26.6), 50);
        else if (shot[1] === 'wide2') me.camAt(V(9.9, 1.55, 31.8), V(12.6, 1.0, 26.4), 46);
        else if (shot[1] === 'cu') {
          const h = H[shot[2]], hp = h.headPos(); hp.y -= 0.03;
          let fwd = V(Math.sin(h.root.rotation.y), 0, Math.cos(h.root.rotation.y));
          if (h.look) { const d = h.look.clone().sub(hp); d.y = 0; d.normalize(); fwd = fwd.lerp(d, 0.6).normalize(); }
          const side = V(fwd.z, 0, -fwd.x);
          const pos = hp.clone().addScaledVector(fwd, shot[2] === 'shamil' ? 0.55 : 0.82).addScaledVector(side, shot[2] === 'shamil' ? -0.55 : 0.22); pos.y += 0.02;
          me.camAt(pos, hp, 32); me.fill.position.copy(pos).add(V(0, 0.2, 0)); me.fill.intensity = 1.2;
        }
        if (shot[1] !== 'cu') me.fill.intensity = 0;
        // fade across the stand-up → sit cut before the myth
        me.fade(Math.max(env(t, T_MYTH - 1.55, T_MYTH - 0.85, 0.35, 0.35), 1 - ramp(t, 0, 0.8), ramp(t, T_END - 0.6, T_END)));
        me.subFor(all, t);
      },
    };
    // ======================= ALARMS: lights out, megaphone x3, Shamil: "check the cameras" =======================
    const A = L.CMD_MEGAPHONE, cams = mk('SH_CAMS');
    const megs = A.starts.map(s => Object.assign({}, A, { at: s }));
    const flee = {
      petrovich: [[ACX - 0.35, 25.25], [11.1, 33.3], [15.2, 33.4], [18.5, 30.2]], grisha: [[ACX - 0.35, 26.4], [10.9, 33.0], [15.0, 33.2], [18.5, 29.6]],
      sanych: [[ACX - 0.35, 27.55], [11.0, 32.8], [15.1, 33.0], [18.6, 30.4]], misha: [[ACX - 0.35, 28.75], [11.2, 33.5], [15.3, 33.6], [18.4, 29.8]],
      lyosha: [[NRX + 0.4, 25.7], [14.3, 27.5], [14.6, 29.6], [18.5, 30.0]] };
    const fleeT = { petrovich: 8.5, grisha: 6.2, sanych: 9.6, misha: 7.0, lyosha: 5.4 };
    const eyeA = V(13.95, 1.7, 27.1);
    S.alarms = {
      dur: 34.2, next: 'monitors', skippable: true,
      events: [{ t: 0.0, sfx: 'klaxon', vol: 0.35, opts: { loop: true }, key: 'klax' }, { t: 26.4, fn: () => { const k = me.keyed.klax; if (k && k.isPlaying) k.stop(); } }, { t: 0.45, sfx: 'alarmBreak', vol: 0.9 }, ...megs.map(m => ({ t: m.at, file: A.audio, opts: { filter: 'megaphone' }, vol: 1.1 })),
        { t: cams.at, file: cams.audio }, { t: 3.2, sfx: 'tick', vol: 0.6 }, { t: cams.at - 0.2, sfx: 'tick', vol: 0.5 }],
      enter() {
        me.lamps.forEach(l => l.intensity = 0); me.lampBulbs.forEach(b => b.material.color.setRGB(0, 0, 0));
        me.saveFluoro ||= me.fluoro.list.map(f => f.kind);
        me.fluoro.list.forEach(f => { if (f.p.x < 17 && f.p.z < 40) f.kind = 'off'; });
        for (const n of NAMES) me.spoons[n].visible = false;
        H.shamil.talk = [{ cues: lipsFor('vo_sh_cams'), t0: cams.at }]; for (const n of WORKERS) H[n].talk = [];
        me.torchHand.clear(); me.torchHand.add(me.P.torch); me.P.torch.position.set(0.0, 0.03, 0.06); me.P.torch.rotation.set(0, 0, 0);
      },
      exit() { },
      eval(t) {
        for (const n of WORKERS) {
          const h = H[n], ts = 0.9 + NAMES.indexOf(n) * 0.25, tf = fleeT[n], len = pathLen(flee[n]), te = tf + len / 2.6;
          h.fx = { sway: 0.5 }; h.face = { wide: env(t, ts, tf + 3, 0.3, 1), browUp: env(t, ts, tf + 2, 0.3, 1) * 0.8 };
          if (t < tf) { me.seat(h, SEATS[n]); h.evalClips([{ t: -1, clip: 'sit_idle' }, { t: ts, clip: 'stand_up', loop: false, fade: 0.2 }, { t: ts + 1.0, clip: 'look_around', fade: 0.4 }], t);
            if (t > ts + 0.9) { const s = SEATS[n]; h.place(s[0] + (s[2] > 0 ? -0.35 : 0.4), 0, s[1], s[2]); }
            h.look = me.cam.position.clone().add(V(0, 0.4, 3)); }
          else { const p = pathAt(flee[n], tf, 2.6, t); h.place(p.x, 0, p.z, p.yaw); h.evalClips([{ t: tf, clip: 'jog', fade: 0.3 }], t); h.look = null; h.root.visible = t < te + 0.2; }
        }
        const sh = H.shamil, fx = sh.fx = { sway: 0.5 }; sh.face = { browDown: 0.5 }; sh.reach = [];
        const tWalk = 32.3;
        if (t < tWalk) {
          sh.place(SH_MYTH_SEAT[0] + (t > 1.6 ? 0.55 : 0), 0, SH_MYTH_SEAT[1] + (t > 1.6 ? 0.2 : 0), t > 1.6 ? Math.PI * 0.82 : SH_MYTH_SEAT[2]);
          sh.evalClips([{ t: -1, clip: 'sit_idle2' }, { t: 1.2, clip: 'stand_up', loop: false, fade: 0.2 }, { t: 2.2, clip: 'look_around', fade: 0.4 }, { t: 12, clip: 'idle', fade: 0.6 }], t);
          me.cueLayers(sh, cams, cams.at, t, fx); fx.torchUp = Math.max(fx.torchUp || 0, ramp(t, cams.at - 0.3, cams.at + 0.4) * (1 - ramp(t, cams.at + 3.0, cams.at + 3.3)) * 0.9);
          sh.look = t > 22 ? me.cam.position.clone() : V(18, 1.5, 30);
        } else { const p = pathAt([[SH_MYTH_SEAT[0] + 0.55, SH_MYTH_SEAT[1] + 0.2], [14.7, 29.5], [18.5, 30]], tWalk, 1.6, t); sh.place(p.x, 0, p.z, p.yaw); sh.evalClips([{ t: tWalk, clip: 'walk', fade: 0.3 }], t); sh.look = null; }
        const torchOn = t > cams.at - 0.2; const sp = me.P.torch.userData.spot; sp.intensity = torchOn ? 40 : 0;
        // camera: stand up, look at the fleeing workers, then at Shamil
        const k = ramp(t, 1.1, 2.0), eye = lerpV(EYE_SIT, eyeA, k); eye.y += Math.sin(t * 1.4) * 0.006;
        const tg = keysV([[0, V(11.8, 1.2, 27)], [2.4, V(11.6, 1.5, 28)], [6, V(12.0, 1.4, 31.0)], [11, V(15.5, 1.5, 33.0)], [16, V(17.5, 1.6, 30.5)], [21, V(16.5, 1.6, 30.0)],
          [24.5, sh.headPos()], [34, sh.headPos()]], t);
        me.camAt(eye, tg, 62);
        me.fl.on = t > 3.2;
        // red alarm pulse + lights-out
        me.red.intensity = t > 0.45 && t < 26.4 ? (0.5 + 0.5 * Math.sin(t * 5)) * 7 : 0;
        me.fade(Math.max(1 - ramp(t, 0, 0.25) > 0.99 ? 0 : 0, ramp(t, 33.3, 34.2)));
        me.subFor([...megs, cams], t);
      },
    };
    // ======================= SECURITY ROOM: CCTV, shotgun, the closet hero moment, farewell =======================
    const ang = mk('SH_MON_ANGRY', 4.0), gun = mk('SH_MON_SHOTGUN', 7.2), bye = mk('SH_MON_FAREWELL', 20.2);
    const T_DOOR_SHUT = 14.0, T_FLICK = 15.3, T_OUT = 16.3, T_BYE = bye.at, T_LEAVE = T_BYE + 16.45, T_ENDM = T_LEAVE + 7.2;
    this.monInfo = { T_DOOR_SHUT, T_FLICK, T_OUT, T_BYE, T_LEAVE };
    const fightCast = ['misha', 'grisha', 'sanych'];
    const desk = [44.0, 10.2], rack = [46.05, 4.95], closetIn = [51.3, 7.75], heroSpot = [49.65, 7.8];
    S.monitors = {
      dur: T_ENDM, next: null, skippable: true,
      events: [{ t: ang.at, file: ang.audio }, { t: gun.at, file: gun.audio }, { t: bye.at, file: bye.audio },
        { t: ang.at + 1.95 + 0.35, sfx: 'slap', vol: 1 }, { t: 3.6, sfx: 'static', vol: 0.06 }, { t: 3.8, sfx: 'shot', vol: 0.35, opts: { filter: 'muffle' } }, { t: 4.5, sfx: 'shot', vol: 0.3, opts: { filter: 'muffle' } },
        { t: 6.4, sfx: 'shot', vol: 0.35, opts: { filter: 'muffle' } }, { t: 7.0, sfx: 'static', vol: 0.25 }, { t: gun.at + 3.88, sfx: 'clack', vol: 0.9 },
        { t: T_DOOR_SHUT, sfx: 'doorBang', vol: 0.8 }, { t: 14.9, sfx: 'clack', vol: 0.35, opts: { filter: 'muffle' } }, { t: T_FLICK, sfx: 'buzz', vol: 0.25 }, { t: T_OUT, sfx: 'doorBang', vol: 1.0 },
        { t: T_LEAVE + 0.3, sfx: 'clack', vol: 0.5 }],
      cast: ['shamil', ...fightCast],
      enter() {
        me.lamps.forEach(l => l.intensity = 0);
        for (const n of NAMES) { me.spoons[n].visible = false; H[n].talk = []; }
        H.shamil.talk = [ang, gun, bye].map(l => ({ cues: lipsFor(l.audio.replace('.m4a', '')), t0: l.at }));
        me.torchHand.clear(); me.shotgunHand.clear(); me.P.rackPose(); me.P.setDoor(0); me.P.bulb(0);
        fightCast.forEach((n, i) => { const g = me.fightGuns?.[i]; });
        if (!me.fightGuns) { me.fightGuns = fightCast.map(n => { const g = buildGunClone(me.P.shotgun); H[n].attach(g, 'hand_r', [0, 0.02, 0.03], [0, 0, 0]); return g; }); }
        me.robot.show(); me.robot.play('walk', 0.05);
      },
      exit() { me.robot.hide(); me.fightGuns && me.fightGuns.forEach(g => g.visible = false); },
      eval(t) {
        const sh = H.shamil, fx = sh.fx = {}; sh.face = {};
        let segs, x, z, yaw;
        // walk-in → desk → rack → closet → hero → farewell → leave
        if (t < 3.0) { const p = pathAt([[36.6, 10.0], [desk[0], desk[1]]], 0, 2.4, t); x = p.x; z = p.z; yaw = t > 2.7 ? 0 : p.yaw; }
        else if (t < gun.at) { x = desk[0]; z = desk[1]; yaw = 0; }
        else if (t < gun.at + 2.2) { const p = pathAt([[desk[0], desk[1]], [rack[0], rack[1] + 0.8], [rack[0], rack[1]]], gun.at, 3.0, t); x = p.x; z = p.z; yaw = Math.PI; }
        else if (t < gun.at + 4.3) { x = rack[0]; z = rack[1]; yaw = keysN([[gun.at + 2.2, Math.PI], [gun.at + 3.4, Math.PI], [gun.at + 3.9, Math.PI * 0.62]], t); }
        else if (t < T_DOOR_SHUT) { const p = pathAt([[rack[0], rack[1]], [48.8, 6.6], [50.2, 7.75], [closetIn[0], closetIn[1]]], gun.at + 4.3, 2.2, t); x = p.x; z = p.z; yaw = p.yaw; }
        else if (t < T_OUT) { x = closetIn[0]; z = closetIn[1]; yaw = -Math.PI / 2; }
        else if (t < T_LEAVE) { const p = pathAt([[closetIn[0] - 0.6, closetIn[1]], [heroSpot[0], heroSpot[1]]], T_OUT, 1.6, t); x = p.x; z = p.z; yaw = -Math.PI / 2 + (t > T_BYE + 3 ? -0.35 : 0) * ramp(t, T_BYE + 3, T_BYE + 4); }
        else { const p = pathAt([[heroSpot[0], heroSpot[1]], [46.5, 9.4], [40.0, 9.8], [36.4, 9.9]], T_LEAVE, 1.25, t); x = p.x; z = p.z; yaw = p.yaw;
          if (t > T_LEAVE + 5.6) { yaw = keysN([[T_LEAVE + 5.6, p.yaw], [T_LEAVE + 6.0, p.yaw + 2.6]], t); } }
        sh.place(x, F, z, yaw); sh.root.visible = !(t > T_DOOR_SHUT - 0.2 && t < T_OUT - 0.05) && t < T_ENDM - 0.3;
        segs = [{ t: -1, clip: 'walk' }, { t: 2.8, clip: 'idle', fade: 0.4 }, { t: gun.at, clip: 'walk', fade: 0.25, speed: 1.3 }, { t: gun.at + 2.0, clip: 'interact', loop: false, fade: 0.25 },
          { t: gun.at + 3.3, clip: 'idle', fade: 0.4 }, { t: gun.at + 4.2, clip: 'walk', fade: 0.3, speed: 1.15 }, { t: T_DOOR_SHUT, clip: 'idle' },
          { t: T_OUT, clip: 'walk', fade: 0.1, speed: 1.1 }, { t: T_OUT + 0.85, clip: 'idle', fade: 0.35 }, { t: T_LEAVE, clip: 'walk', fade: 0.4 }];
        sh.evalClips(segs, t);
        me.cueLayers(sh, ang, ang.at, t, fx);
        for (const c of gun.cues) if (c.cue === 'grin') fx.grin = env(t, gun.at + c.t, gun.at + 4.5, 0.3, 0.5);
        fx.laugh = env(t, gun.at + 3.64, gun.at + 5.0, 0.2, 0.5) * 0.9;
        if (t > ang.at && t < gun.at) fx.angry = env(t, ang.at, gun.at, 0.3, 0.5); if (t > 3.0 && t < gun.at) fx.leanIn = env(t, 3.0, gun.at, 0.5, 0.4) * 0.7;
        // shotgun: rack → hand (carry) → planted (hero) → shoulder carry (leave)
        const hasGun = t > gun.at + 2.55;
        const hero = env(t, T_OUT + 0.55, T_LEAVE + 0.2, 0.55, 0.6);
        fx.power = hero; fx.proudNod = env(t, T_OUT + 2.2, T_BYE + 0.2, 0.4, 0.4) ; fx.sway = 0.3 * (1 - hero);
        // farewell: relax a little while talking, point at monitors / pipes / the pistol table
        const bt = t - T_BYE;
        sh.pointAt = null;
        if (bt > 0 && bt < 16.8) {
          fx.power = hero * (bt < 4.5 ? 1 : 0.55); fx.gesture = bt > 4.5 ? 0.35 : 0;
          const pts = [[5.04, V(44, F + 1.2, 11.3)], [9.23, V(42, F + 0.5, 16)], [14.27, V(38.6, F + 0.8, 6.5)]];
          for (const [ct, p] of pts) { const w = env(bt, ct, ct + 2.6, 0.4, 0.5); if (w > 0) { sh.pointAt = p; sh.pointW = w; } }
          fx.grin = 0.6; fx.nod = env(bt, 0, 2.4, 0.4, 0.5) * 0.5;
        }
        sh.reach = sh.pointAt ? [{ arm: 'l', target: sh.pointAt, w: sh.pointW * 0.9, bend: 0 }] : [];
        if (hero > 0.01) {   // hero arms (char space: +X = his left, +Z = forward): gun hand at the right shoulder, left fist on the hip
          sh.root.updateMatrixWorld(true); const L = (x, y, z) => sh.root.localToWorld(V(x, y, z));
          sh.reach.push({ arm: 'r', target: L(-0.14, 1.47, 0.2), w: hero, bend: L(-0.33, 1.27, 0.1) });
          if (!sh.pointAt) sh.reach.push({ arm: 'l', target: L(0.19, 1.06, 0.05), w: hero, bend: L(0.42, 1.25, -0.05) });
        }
        sh.look = t > T_OUT + 0.9 && t < T_LEAVE ? me.cam.position.clone() : (t < gun.at && t > 2.8 ? V(43.0, F + 1.15, 11.3) : null);
        if (t > T_OUT + 0.9 && t < T_BYE) sh.lookW = 0.35;   // hero: chin up, eyes on the horizon
        else sh.lookW = 1;
        // beard + fur in the closet draft (hero), gusts on the nod
        const wind = env(t, T_OUT, T_BYE + 6, 0.2, 2.0) * (0.75 + 0.25 * Math.sin(t * 3.3)) + env(t, T_OUT + 3.2, T_OUT + 4.0, 0.15, 0.4) * 0.8;
        sh.U.wind.value.set(-0.25 * wind, 0.15 * wind, 1.0 * wind);
        me.heroGun = { hasGun, hero, t };
        // door + bulb
        me.P.setDoor(t < T_DOOR_SHUT - 1.2 ? 0 : t < T_DOOR_SHUT ? 1.45 * (1 - ramp(t, T_DOOR_SHUT - 0.35, T_DOOR_SHUT)) * ramp(t, T_DOOR_SHUT - 1.2, T_DOOR_SHUT - 0.9) : t < T_OUT ? 0 : 1.75 * ramp(t, T_OUT, T_OUT + 0.18) - 0.15 * ramp(t, T_OUT + 0.18, T_OUT + 0.6));
        const fl = t < T_FLICK ? 0 : t < T_FLICK + 0.9 ? ([1, 0, 0, 1, 1, 0, 1, 0, 1, 1][Math.floor((t - T_FLICK) / 0.09)] ?? 1) : 1;
        me.P.bulb(t < T_ENDM ? fl * (t > T_LEAVE + 6 ? 1 - ramp(t, T_LEAVE + 6, T_ENDM) : 1) : 0);
        // CCTV fight (CAM 01) 3.5–7.2
        const cctvOn = (t > 3.5 && t < 5.15) || (t > 6.25 && t < 7.35);
        if (cctvOn && me.cctv.mode !== 'on') me.cctv.open(0); if (!cctvOn && me.cctv.mode === 'on') me.cctv.close();
        me.cctv.feeds[0].ovMat.uniforms.uStatic.value = t > 7.0 ? 1 : (t > 3.5 && t < 3.62 ? 0.8 : 0);
        me.cctv.feeds[0].monMat.uniforms.uStatic.value = t > 7.0 && t < gun.at + 6 ? 1 : 0;
        me.fight(t);
        // camera
        const camShot = (pos, look, fov) => me.camAt(pos, look, fov);
        const head = sh.headPos();
        if (t < 3.5) camShot(V(37.4, F + 1.68, 9.2).lerp(V(41.6, F + 1.68, 8.9), ramp(t, 0, 3.4)), keysV([[0, V(40, F + 1.5, 10)], [2.5, head], [3.5, V(44, F + 1.2, 11.2)]], t), 62);
        else if (t < 7.4) camShot(V(42.6, F + 1.62, 8.7), t < 5.15 || t > 6.2 ? V(44, F + 1.2, 11.3) : head, t < 5.15 || t > 6.2 ? 58 : 46);
        else if (t < T_DOOR_SHUT + 0.2) camShot(V(43.2, F + 1.66, 8.4), head.clone().add(V(0, -0.1, 0)), 58);
        else if (t < T_BYE + 4.5) {   // low angle hero push-in, then a front hold
          const T_HOLD = T_OUT + 2.3, k = ramp(t, T_OUT - 0.3, T_HOLD);
          if (t < T_HOLD) camShot(V(46.7, F + 0.3, 8.5).lerp(V(47.85, F + 0.42, 8.05), k), V(head.x, F + 1.45 + 0.22 * k, head.z - 0.1), 48 - 8 * k);
          else camShot(V(47.85, F + 1.5, 7.92).lerp(V(48.0, F + 1.52, 7.88), ramp(t, T_HOLD, T_BYE + 4.5)), V(head.x, F + 1.45, head.z - 0.12), 47);
        } else if (t < T_LEAVE + 3) camShot(V(47.2, F + 1.66, 8.3), head.clone().add(V(0, -0.08, 0)), 56);
        else camShot(V(47.2, F + 1.66, 8.3), head.clone().add(V(0, -0.1, 0)), 56);
        me.fl.on = false;
        me.fade(Math.max(1 - ramp(t, 0, 0.7), ramp(t, T_ENDM - 1.0, T_ENDM)));
        me.subFor([ang, gun, bye], t);
        document.getElementById('sub').classList.toggle('small', t > T_OUT && t < T_BYE + 4.5);
        // hero lighting: warm low-front key + cool rim so the face, the grin and the beard read
        const hk = env(t, T_FLICK + 0.6, T_LEAVE, 0.4, 0.8) * (t < T_FLICK + 0.9 ? fl : 1);
        const hy = sh.root.rotation.y, fw = V(Math.sin(hy), 0, Math.cos(hy)), hp = head;
        me.heroKey.position.copy(hp).addScaledVector(fw, 1.3).add(V(0, -0.55, 0)).addScaledVector(V(fw.z, 0, -fw.x), -0.35);
        me.heroKey.target.position.copy(hp).add(V(0, -0.15, 0)); me.heroKey.intensity = 5.5 * hk;
        me.heroRim.position.copy(hp).addScaledVector(fw, -0.7).addScaledVector(V(fw.z, 0, -fw.x), 0.6).add(V(0, 0.35, 0)); me.heroRim.intensity = 2.2 * hk;
      },
      post(t) { me.heroProps(t); },
    };
  }
  // after Shamil's pose is evaluated: place the shotgun + derived arm aims
  heroProps(t) {
    const sh = this.H.shamil, P = this.P, g = P.shotgun, hg = this.heroGun; if (!hg) return;
    if (!hg.hasGun) { if (g.parent !== this.scene) P.rackPose(); return; }
    const hand = sh.worldPos('hand_r');
    if (hg.hero > 0.5) {   // propped on the right shoulder: grip in the right hand at the chest, barrels up and back over the shoulder
      this.scene.add(g);
      const yaw = sh.root.rotation.y, fw = V(Math.sin(yaw), 0, Math.cos(yaw)), rt = V(-fw.z, 0, fw.x);
      const dir = V(0, 0.78, 0).addScaledVector(fw, -0.3).addScaledVector(rt, 0.5).normalize();   // angled out past the right shoulder: a clear silhouette
      g.position.copy(hand).addScaledVector(dir, 0.3);   // hand on the wrist of the stock, barrels resting back over the shoulder
      g.up.copy(rt); g.lookAt(g.position.clone().add(dir));
    } else {               // carried in the right hand, muzzle down-forward
      this.shotgunHand.add(g); g.position.set(0.0, 0.0, 0.0); g.rotation.set(0, 0, 0);
      g.quaternion.setFromEuler(new THREE.Euler(-0.2, 0, 0));
      // orient in world: barrels forward-down along the body direction
      const yaw = sh.root.rotation.y, q = new THREE.Quaternion().setFromEuler(new THREE.Euler(0.55, yaw, 0, 'YXZ'));
      const pq = new THREE.Quaternion(); g.parent.getWorldQuaternion(pq); g.quaternion.copy(pq.invert().multiply(q));
      g.position.set(0, 0, 0);
    }
  }
  // the CCTV fight in the main hall (CAM 01): three workers with shotguns vs the robot; non-gory (sparks, knock-back out of frame, cut to static)
  fight(t) {
    const H = this.H, r = this.robot, P = this.P;
    const base = [[36.6, 35.6], [35.2, 37.0], [37.9, 37.4]];   // mid-frame in CAM 01
    this.fightLight.intensity = t > 3.3 && t < 7.4 ? 9 : 0;
    // CAM 01 is re-aimed at the fight for this scene (a closer, unobstructed angle); restored in finish()
    const fc = this.cctv.feeds[0].cam; if (!this.cam01) this.cam01 = { p: fc.position.clone(), q: fc.quaternion.clone() };
    if (t < 7.6) { fc.position.set(45.6, 4.6, 27.4); fc.lookAt(36.8, 1.1, 36.2); fc.updateMatrixWorld(); }
    ['misha', 'grisha', 'sanych'].forEach((n, i) => {
      const h = H[n], kb = n === 'grisha' && t > 6.55;
      h.root.visible = t < 7.4; h.place(base[i][0] - (kb ? 3.2 * ramp(t, 6.55, 7.1) : 0), 0, base[i][1] - (kb ? 0.8 * ramp(t, 6.55, 7.1) : 0), Math.atan2(41.5 - base[i][0], 30.5 - base[i][1]));
      h.evalClips(kb ? [{ t: 6.55, clip: 'knockback', loop: false, fade: 0.05 }] : [{ t: -1, clip: 'pistol_idle', off: i * 0.4 }], t);
      h.fx = { aimGun: 1 }; h.face = { angry: 1, browDown: 1 }; h.look = r.group.position.clone().add(V(0, 2.4, 0)); h.talk = [];
      this.fightGuns && (this.fightGuns[i].visible = true);
    });
    const p = keysV([[3.3, V(42.5, 0, 29.6)], [7.4, V(38.8, 0, 32.6)]], t);
    r.place(p.x, p.z, Math.atan2(-(36.6 - p.x), -(36.4 - p.z))); r.desiredSpeed = 0; r.speed = 0;
    const shotsT = [[3.8, 0], [4.5, 2], [4.9, 1], [6.4, 0], [6.75, 2]];
    P.flashes.forEach(f => { f.s.material.opacity = 0; f.l.intensity = 0; });
    for (const [st, gi] of shotsT) { const d = t - st; if (d >= 0 && d < 0.08) { const n = ['misha', 'grisha', 'sanych'][gi]; const mz = this.fightGuns[gi].localToWorld(V(0, 0.032, 0.85)); const f = P.flashes[gi]; f.s.position.copy(mz); f.s.material.opacity = 1; f.l.position.copy(mz); f.l.intensity = 60; } }
    let sp = -1, sd = 9; for (const [st] of shotsT) { const d = t - st - 0.04; if (d >= 0 && d < sd) { sd = d; sp = st; } }
    P.sparkAt(r.group.position.clone().add(V(0, 2.1, 0)), sp >= 0 ? sd : -1, sp);
  }
}
function buildGunClone(src) { const g = src.clone(true); g.visible = true; return g; }
