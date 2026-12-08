// ليالي الرصاص | نوتشى سفينتسا — M2 (visual pass, hand, robot AI, jumpscare, 6 pipes)
// Boot, renderer, loop, HUD, pipe schedule, debug API (window.__game) and URL params:
//   ?skipIntro=1  ?stub=1 (fake Flutter bridge)  ?debug=1 (FPS + time buttons)  ?spot=<SPOTS key>  ?time=1:40  ?pipe=broken
import * as THREE from 'three';
import { TIME_SCALE, START_MINUTES, PIPE_BREAK_EVERY, MAX_PIXEL_RATIO } from './config.js';
import { SPOTS, UPPER, toCell, cellAt } from './world/factoryLayout.js';
import { Kit, makeMaterials, buildShell } from './world/kit.js';
import { buildProps, buildSkylights } from './world/props.js';
import { placeDetailedProps } from './world/detail.js';
import { setupAtmosphere, Flashlight, Beacons, Dust, Fluoro } from './world/lights.js';
import { PostFX } from './fx/post.js';
import { PipeSystem, steamUniforms } from './world/pipes.js';
import { CCTV } from './world/cameras.js';
import { Minimap } from './world/minimap.js';
import { buildNav } from './world/nav.js';
import { Player } from './actors/player.js';
import { buildViewModel } from './actors/viewModel.js';
import { Robot } from './actors/robot.js';
import { Director } from './actors/director.js';
import { RobotAI } from './actors/robotAI.js';
import { Jumpscare } from './fx/jumpscare.js';
import { Input } from './core/input.js';
import { initAudio, loop, oneShot, whenAudio, audio } from './core/audio.js';
import { gameResult, installStub } from './core/bridge.js';
import { say } from './story/subtitles.js';
import { Story } from './story/story.js';
import { HQ } from './actors/human.js';
import { loadVoice, playBuf } from './core/audio.js';
import { NightM4 } from './night/m4.js';

const Q = new URLSearchParams(location.search);
if (Q.get('stub') === '1') installStub();
const $ = id => document.getElementById(id);
const LINES = await fetch('js/story/lines.json').then(r => r.json()).catch(() => ({}));

// ---------- renderer ----------
const renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
renderer.domElement.id = 'gl';
let pixelRatio = Math.min(devicePixelRatio || 1, MAX_PIXEL_RATIO); renderer.setPixelRatio(pixelRatio); renderer.setSize(innerWidth, innerHeight);
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.15; renderer.outputColorSpace = THREE.SRGBColorSpace;
document.body.prepend(renderer.domElement);
const scene = new THREE.Scene();
const cam = new THREE.PerspectiveCamera(70, innerWidth / innerHeight, 0.05, 90); scene.add(cam);

// ---------- world ----------
const env = setupAtmosphere(scene);
const kit = new Kit(makeMaterials());
const shell = buildShell(kit, scene);
buildProps(kit, scene); buildSkylights(scene);
kit.build(scene);
const fl = new Flashlight(scene);
const beacons = new Beacons(scene, [
  [20.45, 9, 30], [83.55, 9, 18], [83.55, 9, 40], [40, 9, 47.55], [64, 9, 47.55], [36.2, 7.6, 12.6], [60, 4.2, 12.4], [76, 10.5, 12.45],
  [32.45, 8, 66], [79.55, 8, 66], [56, 10, 56.45], [10, 4.1, 47.6], [50, 4.1, 52], [74, 4.1, 52], [24, 3.8, 67.6], [44, 7.9, 4.45],
]);
const dust = new Dust(scene);
// failing fluorescent tubes: mess hall (ceiling 6 m) + service corridors (4.6 m)
const fluoro = new Fluoro(scene, [
  [7, 5.7, 20, Math.PI / 2, 'ok'], [13, 5.7, 20, Math.PI / 2, 'dead'], [7, 5.7, 27, Math.PI / 2, 'ok'], [13, 5.7, 27, Math.PI / 2, 'failing'],
  [7, 5.7, 34, Math.PI / 2, 'failing'], [13, 5.7, 34, Math.PI / 2, 'ok'], [10, 5.7, 38.5, 0, 'dead'],
  [10, 4.4, 44, Math.PI / 2, 'failing'], [10, 4.4, 52, Math.PI / 2, 'dead'], [10, 4.4, 60, Math.PI / 2, 'failing'], [14, 4.4, 66, 0, 'ok'],
  [18, 4.4, 30, 0, 'failing'], [50, 4.4, 50, Math.PI / 2, 'failing'], [50, 4.4, 54.5, Math.PI / 2, 'dead'], [74, 4.4, 50, Math.PI / 2, 'failing'], [74, 4.4, 54.5, Math.PI / 2, 'ok'],
]);
// post + volumetrics; quality toggle: ?q=low|high, remembered, switchable from the pause menu
const QKEY = 'nochi_quality';
// auto tier on first run: few cores / little memory → low (fewer fur cards, smaller shadow maps, no volumetrics)
const autoQ = ((navigator.hardwareConcurrency || 8) <= 4 || (navigator.deviceMemory || 8) <= 3) ? 'low' : 'high';
let quality = Q.get('q') || (() => { try { return localStorage.getItem(QKEY); } catch (e) { return null; } })() || autoQ;
const noiseTex = new THREE.TextureLoader().load('tex/grunge_noise.png'); noiseTex.wrapS = noiseTex.wrapT = THREE.RepeatWrapping;
const post = new PostFX(renderer, scene, cam, { quality, noise: noiseTex }); post.fl = fl;
function setQuality(q) {
  quality = q; post.setQuality(q); try { localStorage.setItem(QKEY, q); } catch (e) { }
  const b = document.getElementById('quality'); if (b) b.textContent = q === 'high' ? 'الجودة: عالية' : 'الجودة: منخفضة';
  dust.points.visible = q === 'high';
  const sm = q === 'high' ? 1024 : 512; if (fl.hot.shadow.mapSize.x !== sm) { fl.hot.shadow.mapSize.set(sm, sm); if (fl.hot.shadow.map) { fl.hot.shadow.map.dispose(); fl.hot.shadow.map = null; } }
  HQ.card = q === 'high' ? 1 : 0.45; // applies to humans built after this (story load)
}
setQuality(quality);
const pipes = new PipeSystem(scene);
const [viewModel, details, robot] = await Promise.all([
  buildViewModel(scene, cam),
  placeDetailedProps(scene, kit),
  (async () => { const r = new Robot(scene, kit.mats); await r.load(); return r; })(),
]);
env.viewModel = viewModel.group;
const nav = buildNav();
const director = new Director(nav);
const ai = new RobotAI(robot, nav, director);
const scare = new Jumpscare(renderer, scene, cam, robot); scare.post = post; scare.fl = fl;
const occluders = [];
const collectOccluders = () => {
  occluders.length = 0;
  scene.traverse(o => {
    if (!o.isMesh) return;
    if (o.layers && !(o.layers.mask & 1)) return; // must be on layer 0 (mask bit 0)
    if (o.isPoints || o.isSprite) return;
    let p = o.parent; while (p) { if (p.name === 'robot' || p.name === 'viewModel') return; p = p.parent; }
    occluders.push(o);
  });
};
collectOccluders();
const cctv = new CCTV(scene, renderer);
const minimap = new Minimap($('map'));
const player = new Player(cam, shell.segments, kit.colliders);
player.onStep = pos => { if (ai && ai.state !== 'absent') ai.hear(pos, 0.55); };
window.__shell = shell;
const input = new Input(document.body);
// ---------- story (M3 cutscenes) ----------
const noStory = Q.get('skipIntro') === '1' && !Q.get('story');
const story = new Story({ scene, cam, fl, fluoro, beacons, cctv, robot, post, viewModel });
if (!noStory) { try { await story.load(); } catch (e) { console.error('story load failed', e); } }
story.onDone = () => beginNight();

// poorly running desk fan on the security desk
const fan = (() => {
  const g = new THREE.Group(); g.position.set(49.3, UPPER + 0.8, 11.0); g.rotation.y = Math.PI + 0.5; scene.add(g);
  const m = new THREE.MeshStandardMaterial({ color: 0x6d7a72, roughness: 0.5, metalness: 0.6 }), dm = new THREE.MeshStandardMaterial({ color: 0x2a2c2e, roughness: 0.5, metalness: 0.7 });
  const add = (geo, mat, x, y, z, rx = 0) => { const o = new THREE.Mesh(geo, mat); o.position.set(x, y, z); o.rotation.x = rx; o.castShadow = true; g.add(o); return o; };
  add(new THREE.CylinderGeometry(0.14, 0.16, 0.04, 20), m, 0, 0.02, 0); add(new THREE.CylinderGeometry(0.018, 0.018, 0.32, 8), dm, 0, 0.18, 0);
  const head = new THREE.Group(); head.position.set(0, 0.36, 0); g.add(head);
  const motor = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.07, 0.12, 14), m); motor.rotation.x = Math.PI / 2; motor.position.z = 0.06; head.add(motor);
  const cage = new THREE.Mesh(new THREE.TorusGeometry(0.17, 0.006, 6, 32), dm); cage.position.z = -0.03; head.add(cage);
  for (let i = 0; i < 8; i++) { const s = new THREE.Mesh(new THREE.BoxGeometry(0.004, 0.34, 0.004), dm); s.rotation.z = i * Math.PI / 8; s.position.z = -0.045; head.add(s); }
  const blades = new THREE.Group(); blades.position.z = -0.01; head.add(blades);
  for (let i = 0; i < 3; i++) { const b = new THREE.Mesh(new THREE.BoxGeometry(0.07, 0.15, 0.005), new THREE.MeshStandardMaterial({ color: 0x8c9a92, roughness: 0.4, metalness: 0.3, side: THREE.DoubleSide })); b.position.y = 0.08; const piv = new THREE.Group(); piv.rotation.z = i * Math.PI * 2 / 3; b.rotation.y = 0.35; piv.add(b); blades.add(piv); }
  const st = { speed: 0, target: 1, stall: 5 + Math.random() * 3, t: 0, snd: null, head, blades };
  whenAudio(() => { st.snd = loop('fan', 0.55, g, { max: 9, ref: 0.8 }); });
  st.update = dt => {
    st.t += dt; st.stall -= dt;
    if (st.stall < 0) { st.target = st.target > 0.5 ? 0.08 + Math.random() * 0.15 : 1; st.stall = st.target > 0.5 ? 4 + Math.random() * 5 : 0.5 + Math.random() * 0.8; }
    st.speed += (st.target - st.speed) * (1 - Math.exp(-dt / 0.6));
    blades.rotation.z -= dt * 28 * st.speed; head.rotation.y = Math.sin(st.t * 0.5) * 0.5; head.rotation.x = Math.sin(st.t * 23) * 0.012 * st.speed;
    if (st.snd) { st.snd.setPlaybackRate(0.55 + 0.5 * st.speed); st.snd.setVolume(0.15 + 0.5 * st.speed); }
  };
  return st;
})();

// ---------- state ----------
const G = { gameMin: START_MINUTES, nextBreak: START_MINUTES + PIPE_BREAK_EVERY, started: false, paused: false, over: false, seenRoom: false, lightOn: true, fps: 0, frames: 0, t: 0, twoAM: false, threeAM: false };
const spot = SPOTS[Q.get('spot') || 'messSeat'] || SPOTS.messSeat; player.place(spot.x, spot.z, spot.yaw);
const QT = Q.get('time') || Q.get('t');
if (QT) { const [h, m] = QT.split(':').map(Number); G.gameMin = h * 60 + (m || 0); G.nextBreak = Math.ceil((G.gameMin + 0.01) / PIPE_BREAK_EVERY) * PIPE_BREAK_EVERY; }
export const clockText = () => { const tot = Math.floor(G.gameMin); const h = Math.floor(tot / 60) % 12 || 12, m = tot % 60; return `${h}:${String(m).padStart(2, '0')} AM`; };

function breakPipe(p) {
  if (!p) return; cctv.setAlert(p.def.camera, true);
  if (ai && ai.state !== 'absent') ai.hear(p.group.position, 1.0);
  const l = LINES.m1_pipe; if (l) say(l.ar, 4200, l.speaker);
}
pipes.onFixed = p => { cctv.setAlert(p.def.camera, false); const l = LINES.m1_fixed; if (l) say(l.ar, 3200, l.speaker); };
const m4 = new NightM4({ scene, cam, kit, renderer, player, robot, ai, fl, cctv, pipes, viewModel, env, G, $, say, nav, occluders, clockText, gameResult: (r, t) => gameResult(r, t) });
cctv.onToggle = on => { input.enabled = !on; $('btnPause').style.display = on ? 'none' : ''; oneShot('blip', 0.5); };

// ---------- UI wiring ----------
const hold = (el, on) => { el.addEventListener('pointerdown', e => { e.stopPropagation(); e.preventDefault(); on(true); }); for (const ev of ['pointerup', 'pointerleave', 'pointercancel']) el.addEventListener(ev, e => { e.stopPropagation(); on(false); }); };
hold($('btnFix'), v => input.fixHeld = v);
let skipFill = 0, skipHeld = false;
hold($('skip'), v => skipHeld = v);
function updateSkip(dt) {
  skipFill = skipHeld ? skipFill + dt / 3 : Math.max(0, skipFill - dt * 1.5);
  $('skipRing').setAttribute('stroke-dashoffset', String(283 * (1 - Math.min(1, skipFill))));
  if (skipFill >= 1) { skipFill = 0; skipHeld = false; story.skip(); }
}
const tapBtn = (el, fn) => el.addEventListener('pointerdown', e => { e.stopPropagation(); e.preventDefault(); fn(); });
tapBtn($('btnLight'), () => toggleLight());
tapBtn($('btnCams'), () => cctv.mode === 'on' ? cctv.close() : cctv.open());
tapBtn($('btnPause'), () => setPause(true));
$('resume').addEventListener('click', () => setPause(false));
$('quality').addEventListener('click', () => setQuality(quality === 'high' ? 'low' : 'high'));
$('quit').addEventListener('click', () => { G.over = true; gameResult('quit', clockText()); });
function toggleLight() { if (G.flDead) return; G.lightOn = !G.lightOn; fl.on = G.lightOn; oneShot('tick', 0.6, null, 0.6); }
function setPause(v) { G.paused = v; $('pauseMenu').classList.toggle('show', v); if (audio.ctx) v ? audio.ctx.suspend() : audio.ctx.resume(); }
input.onKey = code => { if (code === 'KeyF') toggleLight(); if (code === 'KeyC' && inRoom()) cctv.mode === 'on' ? cctv.close() : cctv.open(); if (code === 'Escape') cctv.mode === 'on' ? cctv.close() : setPause(!G.paused); };
const ray = new THREE.Raycaster();
input.onTap = (x, y) => { if (cctv.mode === 'on') return; ray.setFromCamera(new THREE.Vector2(x / innerWidth * 2 - 1, -(y / innerHeight) * 2 + 1), cam); const i = cctv.pickMonitor(ray); if (i >= 0) cctv.open(i); };
renderer.domElement.addEventListener('click', e => { if (Q.get('lock') === '1' && !document.pointerLockElement) renderer.domElement.requestPointerLock(); });
const inRoom = () => { const [c, r] = toCell(player.pos.x, player.pos.z); const ch = cellAt(c, r); return ch === 'R'; };


function ensureAudio() { if (!audio.ctx) initAudio(cam); }
function onTwoAM() {
  if (G.twoAM) return; G.twoAM = true; ai.setHour(2);
  ensureAudio();
  oneShot('roar2am', 1.0); oneShot('alarmBreak', 1.0);
  beacons.level = 0; if (G.alarm) G.alarm.setVolume(0);
  if (ai.state === 'absent') ai.spawn(56, 70, 0);
}
function onThreeAM() { if (G.threeAM) return; G.threeAM = true; ai.setHour(3); }
function rewindHours() {
  if (G.debugHold) return;
  ai.despawn(); beacons.level = 1; if (G.alarm) G.alarm.setVolume(0.09);
  G.twoAM = G.threeAM = false; ai.setHour(1);
}
function syncHours() {
  const h = Math.floor(G.gameMin / 60);
  if (h < 2) { if (G.twoAM || G.threeAM) rewindHours(); return; }
  if (!G.twoAM) onTwoAM();
  if (h >= 3 && !G.threeAM) onThreeAM();
  if (h >= 4) m4.onFour();
  if (h >= 5) m4.onFive();
}
function startLose() {
  if (scare.active || G.ending) return; G.ending = true;
  // freeze the player; keep rendering the scare
  G.over = true;
  if (!robot.group.visible) {
    const x = player.pos.x - Math.sin(player.yaw) * 2.2;
    const z = player.pos.z - Math.cos(player.yaw) * 2.2;
    robot.place(x, z, player.yaw + Math.PI);
    robot.show(); robot.play('roar', 0.02);
  }
  scare.start(clockText());
}
function setTime(h, m) {
  G.debugHold = false;
  G.gameMin = h * 60 + (m || 0);
  G.nextBreak = Math.ceil((G.gameMin + 0.01) / PIPE_BREAK_EVERY) * PIPE_BREAK_EVERY;
  syncHours();
}

function startGame() {
  if (G.started || story.active) return; $('intro').style.display = 'none';
  initAudio(cam);
  if (!noStory && story.cur !== undefined && story.S) { story.start(Q.get('story') || 'mess', +(Q.get('st') || 0)); return; }
  beginNight();
}
// gameplay begins at 1:00 AM in the security room (after the story, or straight away with ?skipIntro=1)
function beginNight() {
  if (G.started) return; G.started = true; $('intro').style.display = 'none'; G.gameMin = START_MINUTES; G.nextBreak = START_MINUTES + PIPE_BREAK_EVERY;
  if (!noStory) { const s = SPOTS.security; player.place(s.x, s.z, s.yaw); player.pitch = 0; player.apply(0); robot.hide(); cam.fov = 70; cam.updateProjectionMatrix(); fl.on = G.lightOn = true; $('clock').classList.add('center'); }
  initAudio(cam);
  whenAudio(() => { loop('room', 0.5); loop('hum', 0.05); G.alarm = loop('alarm', 0.09); });
  setTimeout(() => $('clock').classList.remove('center'), 2200);
  whenAudio(() => { loadVoice('vo_lost_0330.m4a'); loadVoice('vo_cmd_phone_0500.m4a'); });
  setTimeout(() => { const l = LINES.m1_start; if (l) say(l.ar, 4500, l.speaker); }, 2600);
}
$('intro').addEventListener('pointerdown', e => { e.stopPropagation(); startGame(); });
if (Q.get('skipIntro') === '1') { $('intro').style.display = 'none'; G.started = true; $('clock').classList.remove('center'); if (Q.get('clockCenter') === '1') $('clock').classList.add('center'); }
if (Q.get('debug') === '1') {
  $('fps').style.display = 'block';
  const bar = $('debugTime');
  if (bar) {
    bar.style.display = 'flex';
    bar.querySelectorAll('button').forEach(b => b.addEventListener('click', e => {
      e.stopPropagation(); const [h, m] = b.dataset.t.split(':').map(Number); setTime(h, m);
    }));
  }
}
// film grain texture
{ const c = document.createElement('canvas'); c.width = c.height = 160; const g = c.getContext('2d'), d = g.createImageData(160, 160); for (let i = 0; i < d.data.length; i += 4) { const v = Math.random() * 255; d.data[i] = d.data[i + 1] = d.data[i + 2] = v; d.data[i + 3] = 255; } g.putImageData(d, 0, 0); $('grain').style.backgroundImage = `url(${c.toDataURL()})`; }

addEventListener('resize', () => { renderer.setSize(innerWidth, innerHeight); cam.aspect = innerWidth / innerHeight; cam.updateProjectionMatrix(); minimap.resize(); if (cctv.mode === 'on') cctv.layout(); });

// ---------- loop ----------
let last = performance.now(), slowFrames = 0;
const dynRes = !navigator.webdriver && Q.get('dynres') !== '0';
function frame(now) {
  requestAnimationFrame(frame);
  let dt = Math.min(0.05, (now - last) / 1000); last = now; if (G.fixedDt) dt = G.fixedDt;
  if (G.paused && !scare.active) return;
  if (G.endingScene) { m4.updateEnding(dt); G.frames++; return; }
  if (scare.active) { scare.update(dt, clockText()); render(); return; }
  if (G.over) return;
  step(dt);
  render();
  G.frames++; G.t += dt;
  if (dynRes) { if (dt > 0.022) slowFrames++; else slowFrames = Math.max(0, slowFrames - 1); if (slowFrames > 40 && pixelRatio > 0.75) { pixelRatio = Math.max(0.75, pixelRatio - 0.15); renderer.setPixelRatio(pixelRatio); slowFrames = 0; } else if (slowFrames > 90 && quality === 'high') { setQuality('low'); slowFrames = 0; } }
}
let fpsAcc = 0, fpsN = 0, hudAcc = 1;
const NIGHT = [
  { min: 3 * 60 + 30, id: 'LOST_0330', file: 'vo_lost_0330.m4a', dur: 7.64, who: '', fn: () => { const o = new THREE.Object3D(); o.position.set(56, 3, 74); scene.add(o); return { parent: o, ref: 30, max: 160, filter: 'muffle' }; } },
  { min: 5 * 60, id: 'CMD_PHONE_0500', file: 'vo_cmd_phone_0500.m4a', dur: 9.82, who: 'القائد', ring: true },
];
function nightEvents() {
  for (const e of NIGHT) {
    if (e.done || G.gameMin < e.min) continue; e.done = true; if (G.gameMin > e.min + 3) continue;
    const txt = story.L && story.L[e.id] ? story.L[e.id].ar : '';
    const go = () => { playBuf(e.file, 1.0, 0, e.fn ? e.fn() : { filter: 'phone' }); if (txt) say(txt, e.dur * 1000 + 600, e.who); };
    if (e.ring) { playBuf('ring', 0.6, 0, {}); setTimeout(go, 2600); } else go();
    G.lastNightEvent = e.id;
  }
}
function step(dt) {
  if (story.active) {
    updateSkip(dt); story.update(dt); player.pos.set(cam.position.x, player.pos.y, cam.position.z);
    fl.update(dt, cam); dust.update(dt, cam, fl); beacons.update(dt, cam.position); fluoro.update(dt, cam.position); fan.update(dt);
    if (details && details.update) details.update(dt, cam.position);
    steamUniforms.uFlPos.value.copy(fl.rig.position); steamUniforms.uFlDir.value.copy(fl.dir); steamUniforms.uOn.value = fl.on ? 1 : 0;
    robot.update(dt, cam, fl, occluders, false);
    return;
  }
  const inp = input.sample();
  if (cctv.mode !== 'on') { player.look(inp.look.dx, inp.look.dy); player.update(dt, inp.move); }
  if (G.started) {
    if (!G.frozen) G.gameMin += dt * TIME_SCALE / 60;
    syncHours(); nightEvents();
    if (G.gameMin >= G.nextBreak && !G.fiveAM) { G.nextBreak += PIPE_BREAK_EVERY; const p = pipes.breakOne(G.gameMin); breakPipe(p); }
    if (!G.fiveAM && pipes.list.length >= 6 && pipes.brokenCount === pipes.list.length) startLose();
  }
  fl.update(dt, cam); viewModel.update(cam, fl, player.bob, G.t); dust.update(dt, cam, fl); beacons.update(dt, player.pos); fluoro.update(dt, player.pos); fan.update(dt);
  if (details && details.update) details.update(dt, player.pos);
  steamUniforms.uFlPos.value.copy(fl.rig.position); steamUniforms.uFlDir.value.copy(fl.dir); steamUniforms.uOn.value = fl.on ? 1 : 0;
  const target0 = pipes.update(dt, cam.position, inp.fix && cctv.mode !== 'on' && !G.fiveAM), target = G.fiveAM ? null : target0;
  if (target && inp.fix && ai && ai.state !== 'absent') ai.hear(target.group.position, 0.4);
  if (G.started && !G.ending) {
    const hourFrac = Math.max(0, (G.gameMin - 120) / 60);
    director.update(dt, player, hourFrac);
    const ev = ai.update(dt, player, occluders, fl.on);
    if (ev === 'catch' && !G.god) startLose();
  }
  robot.update(dt, cam, fl, occluders, ai.state === 'chase');
  const m4x = m4.update(dt);
  // HUD
  $('btnFix').classList.toggle('show', !!target && cctv.mode !== 'on');
  $('fixRing').setAttribute('stroke-dashoffset', String(289 * (1 - (target ? target.progress : 0))));
  const room = inRoom() && !cctv.dead; $('btnCams').classList.toggle('show', room || cctv.mode === 'on');
  if (room && !G.seenRoom) { G.seenRoom = true; const l = LINES.m1_room; if (l) say(l.ar, 4200, l.speaker); }
  const hint = target ? (LINES.m1_hint_fix?.ar || '') : (room && cctv.mode !== 'on' ? 'اضغط على شاشة أو «كاميرات» للمراقبة' : '');
  $('hint').textContent = hint; $('hint').classList.toggle('show', !!hint);
  hudAcc += dt; if (hudAcc > 0.25) { hudAcc = 0; $('clock').textContent = clockText(); }
  minimap.draw(dt, player, pipes, { robot: robot.group.visible ? { x: robot.pos.x, z: robot.pos.z, visible: true } : null, exit: m4x.exit, fires: m4x.fires });
  fpsAcc += dt; fpsN++; if (fpsAcc > 0.5) { G.fps = Math.round(fpsN / fpsAcc); $('fps').textContent = `${G.fps} fps · ${pixelRatio.toFixed(2)}x · hug ${player.stats.hugMult.toFixed(2)}`; fpsAcc = 0; fpsN = 0; }
}
function render() {
  cctv.update(1 / 60, player.pos, env, clockText());
  const bm = beacons.beam(); post.beacon.pos.copy(bm.pos); post.beacon.angle = bm.angle; post.beacon.level = bm.level;
  if (details && details.lampFlicker) post.lampFlicker.set(details.lampFlicker);
  post.render(1 / 60);
  cctv.renderOverlay();
}
function lose() { startLose(); }
function win() { if (G.over) return; G.over = true; gameResult('win', clockText()); }

// ---------- debug / test API ----------
window.__game = {
  m4, story, post, fluoro, beacons, setQuality, G, player, pipes, cctv, fl, cam, scene, renderer, TIME_SCALE, clockText, robot, ai, director, scare, nav, viewModel, details,
  debug: { renderFeeds: () => cctv.feeds.forEach(f => cctv.renderFeed(f, env)),
    teleport(name) { const s = SPOTS[name]; if (s) player.place(s.x, s.z, s.yaw); return !!s; },
    place(x, z, yaw, pitch = 0) { player.place(x, z, yaw); player.pitch = pitch; player.apply(0); fl.update(0, cam); viewModel.update(cam, fl, 0, G.t); },
    look(yaw, pitch) { player.yaw = yaw; player.pitch = pitch; player.apply(0); fl.q.copy(cam.quaternion); fl.update(0, cam); },
    setTime,
    breakPipe() { const p = pipes.breakOne(G.gameMin); breakPipe(p); return !!p; },
    breakAllPipes() { pipes.list.forEach(p => { if (!p.broken) { p.break(G.gameMin); breakPipe(p); } }); },
    openCams(i = -1) { cctv.open(i); }, closeCams() { cctv.close(); },
    simulate(seconds, move = { x: 0, y: 0 }, fix = false) {
      const dt = 1 / 30; const saved = input.sample;
      for (let t = 0; t < seconds; t += dt) {
        input.fixHeld = fix; input.move = move;
        // drive the real step (AI, hours, pipes) without double-sampling look
        const inp = { move, look: { dx: 0, dy: 0 }, fix };
        const sample = input.sample; input.sample = () => inp;
        if (scare.active) { scare.update(dt, clockText()); }
        else if (!G.over) step(dt);
        input.sample = sample;
      }
      input.fixHeld = false;
    },
    spawnRobot(x = 56, z = 32, yaw = 0, state = 'patrol') {
      G.debugHold = true;
      if (!G.twoAM) { G.twoAM = true; ai.setHour(Math.floor(G.gameMin / 60) >= 3 ? 3 : 2); beacons.level = 0; }
      ai.spawn(x, z, yaw); ai.timer = 0; if (state === 'chase') { ai.state = 'chase'; robot.play('run', 0.05); ai.goTo(player.pos.x, player.pos.z); } else { robot.play(state === 'idle' ? 'idle' : 'walk', 0.05); }
      robot.update(0, cam, fl, occluders, state === 'chase');
    },
    poseHand(p) { viewModel.setPose(p || 'normal'); viewModel.update(cam, fl, 0, G.t); },
    startJumpscare() { startLose(); },
    pumpScare(seconds) { const dt = 1 / 30; for (let t = 0; t < seconds; t += dt) scare.update(dt, clockText()); },
    stats() { const i = renderer.info; return { calls: i.render.calls, triangles: i.render.triangles, points: i.render.points, geometries: i.memory.geometries, textures: i.memory.textures, pipes: pipes.list.length, broken: pipes.brokenCount, nav: nav.nodes.length, ai: ai.state, visibleLit: robot.visibleLit, twoAM: G.twoAM, threeAM: G.threeAM }; },
    shoot() { m4.shoot(); }, sprint(v) { m4.sprintOn = !!v; },
    openDoor() { G.gameMin = 5 * 60 + 21; if (!G.fiveAM) syncHours(); m4.openDoor(); },
    escape() { m4.startEnding(); },
    endingStep(dt = 1 / 30, n = 1) { for (let i = 0; i < n; i++) m4.updateEnding(dt); },
    god(v = true) { G.god = v; },
    win, lose, renderNow() { if (scare.active) scare.update(1 / 60, clockText()); else step(1 / 60); render(); },
    start: startGame,
    story: (name = 'mess', t = 0) => { if (!story.active) { $('intro').style.display = 'none'; story.start(name, t); } else story.enter(name, t); },
    storySeek: t => { story.t = t; story.fired.clear(); for (const e of story.cur.events || []) if (e.t < t) story.fired.add(e); story.evaluate(t); for (let i = 0; i < 2; i++) story.evaluate(t); },
    storyStep: (dt = 1 / 30, n = 1) => { for (let i = 0; i < n; i++) { story.t += dt; story.evaluate(story.t); fluoro.update(dt, cam.position); beacons.update(dt, cam.position); } },
    skipHold(v) { skipFill = v; $('skipRing').setAttribute('stroke-dashoffset', String(283 * (1 - v))); },
  },
};
// wait for textures + font, then reveal
await Promise.race([new Promise(r => { THREE.DefaultLoadingManager.onLoad = r; }), new Promise(r => setTimeout(r, 6000))]);
try { await document.fonts.load('700 20px Kufi'); } catch (e) { }
syncHours();
player.apply(0); fl.update(0, cam); viewModel.update(cam, fl, 0, 0);
$('loading').style.display = 'none';
requestAnimationFrame(t => { last = t; frame(t); });
setTimeout(() => { window.__ready = true; document.title = 'READY'; }, 800);
