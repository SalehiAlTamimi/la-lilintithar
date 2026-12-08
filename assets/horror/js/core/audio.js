// Procedural audio (no recorded assets in M1). Web Audio unlocks on the first tap (the intro note).
// 3D sources use PannerNode/HRTF through THREE.PositionalAudio with a LINEAR roll-off and a hard
// maxDistance, so e.g. steam is audible ONLY when the player is near it (spec).
import * as THREE from 'three';

let listener = null, ctx = null; const buffers = {};
export const audio = { ready: false, listener: null, sources: [], master: null };

export function initAudio(camera) {
  if (audio.ready) return;
  try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { }
  listener = new THREE.AudioListener(); camera.add(listener); ctx = listener.context;
  if (ctx.state === 'suspended') ctx.resume();
  audio.listener = listener; audio.ready = true; audio.ctx = ctx;
  listener.setMasterVolume(0.9);
  makeBuffers();
  for (const s of pending) s(); pending.length = 0;
}
const pending = [];
export const whenAudio = fn => audio.ready ? fn() : pending.push(fn);

// ---- buffer synthesis ----
function buf(sec, ch, fill) { const b = ctx.createBuffer(ch, Math.floor(ctx.sampleRate * sec), ctx.sampleRate); for (let c = 0; c < ch; c++) fill(b.getChannelData(c), ctx.sampleRate, c); return b; }
function loopFade(d, sr) { const n = Math.floor(sr * 0.05); for (let i = 0; i < n; i++) { const k = i / n; d[i] = d[i] * k + d[d.length - n + i] * (1 - k); } }
function makeBuffers() {
  // room tone: brown noise, gentle
  buffers.room = buf(6, 2, (d, sr) => { let l = 0; for (let i = 0; i < d.length; i++) { l = (l + 0.02 * (Math.random() * 2 - 1)) / 1.02; d[i] = l * 2.4; } loopFade(d, sr); });
  // electrical hum 50 Hz + harmonics with slow wobble
  buffers.hum = buf(4, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = 0.25 * Math.sin(2 * Math.PI * 50 * t) + 0.12 * Math.sin(2 * Math.PI * 100 * t) + 0.06 * Math.sin(2 * Math.PI * 150 * t + Math.sin(t * 2)); } });
  // alarm klaxon (two-tone, already "distant": soft square, low-passed)
  buffers.alarm = buf(2, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr, f = t % 1 < 0.5 ? 440 : 349; const env = Math.min(1, (t % 0.5) * 20) * Math.min(1, (0.5 - t % 0.5) * 20); const sq = Math.tanh(4 * Math.sin(2 * Math.PI * f * t)); lp += 0.08 * (sq - lp); d[i] = lp * env * 0.9; } });
  // steam hiss: high-passed noise with turbulent amplitude
  buffers.steam = buf(3, 1, (d, sr) => { let h = 0, p = 0, a = 0.7; for (let i = 0; i < d.length; i++) { const w = Math.random() * 2 - 1; h = 0.85 * (h + w - p); p = w; if (i % 400 === 0) a = 0.6 + 0.4 * Math.random(); d[i] = h * 0.45 * a; } loopFade(d, sr); });
  // steam burst (break): bang + hiss swell
  buffers.burst = buf(1.6, 1, (d, sr) => { let h = 0, p = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; const w = Math.random() * 2 - 1; h = 0.9 * (h + w - p); p = w; const bang = Math.exp(-t * 30) * Math.sin(2 * Math.PI * 70 * t) * 1.2; d[i] = bang + h * 0.7 * Math.min(1, t * 6) * Math.exp(-t * 0.8); } });
  // desk fan: blade whoosh at ~14 Hz + rattle ticks
  buffers.fan = buf(2, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.05 * ((Math.random() * 2 - 1) - lp); const blade = 0.55 + 0.45 * Math.sin(2 * Math.PI * 14 * t); const rattle = (Math.sin(2 * Math.PI * 7 * t) > 0.97 ? (Math.random() * 2 - 1) * 0.5 : 0); d[i] = lp * 2.2 * blade + rattle * 0.35 + 0.08 * Math.sin(2 * Math.PI * 120 * t); } loopFade(d, sr); });
  // footstep on concrete
  buffers.step = buf(0.18, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.25 * ((Math.random() * 2 - 1) - lp); d[i] = (lp * 1.5 + Math.sin(2 * Math.PI * 90 * t) * 0.6) * Math.exp(-t * 38); } });
  // ratchet tick while fixing
  buffers.tick = buf(0.05, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = (Math.random() * 2 - 1) * Math.exp(-t * 160) * 0.8 + Math.sin(2 * Math.PI * 1800 * t) * Math.exp(-t * 120) * 0.3; } });
  // relief "valve closed" clunk
  buffers.clunk = buf(0.5, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = Math.sin(2 * Math.PI * (110 - t * 60) * t) * Math.exp(-t * 9) + (Math.random() * 2 - 1) * Math.exp(-t * 60) * 0.4; } });
  // CRT/CCTV blip + static
  buffers.blip = buf(0.25, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = (Math.random() * 2 - 1) * 0.25 * Math.exp(-t * 14) + Math.sin(2 * Math.PI * 15700 * t) * 0.05; } });
  // robot footstep: heavy metal-on-concrete, layered thud
  buffers.botStep = buf(0.32, 1, (d, sr) => { let lp=0; for (let i=0;i<d.length;i++){ const t=i/sr; lp+=0.15*((Math.random()*2-1)-lp);
    d[i]=(lp*2.2 + Math.sin(2*Math.PI*(55-t*40)*t)*1.1)*Math.exp(-t*10) + (Math.random()*2-1)*Math.exp(-t*30)*0.4; } });
  // running loop: quicker overlapping impacts
  buffers.botRun = buf(0.55, 1, (d, sr) => { let lp=0; for (let i=0;i<d.length;i++){ const t=i/sr; const hit=Math.exp(-((t%0.18)*22))*Math.sin(2*Math.PI*70*t);
    lp+=0.12*((Math.random()*2-1)-lp); d[i]=hit*0.9 + lp*1.2*Math.exp(-((t%0.18)*8)); } loopFade(d,sr); });
  // 2 AM roar / alarm-break: long metallic screech + sub drop + falling-glass grit (original)
  buffers.roar2am = buf(2.8, 2, (d, sr, c) => { for (let i=0;i<d.length;i++){ const t=i/sr;
    const env=Math.min(1,t*8)*Math.exp(-t*0.7)* (t<0.15? t/0.15 : 1);
    const screech=Math.tanh(3*Math.sin(2*Math.PI*(780-t*180+40*Math.sin(t*30))*t + c))*0.5;
    const sub=Math.sin(2*Math.PI*(38-t*8)*t)*Math.exp(-t*1.2);
    const grit=(Math.random()*2-1)*Math.exp(-t*1.4)*0.35;
    d[i]=(screech+sub*1.2+grit)*env; } });
  // alarm break sweep (one-shot)
  buffers.alarmBreak = buf(1.4, 1, (d, sr) => { let lp=0; for (let i=0;i<d.length;i++){ const t=i/sr; const f=900-t*600;
    lp+=0.2*((Math.random()*2-1)-lp); d[i]=(Math.sin(2*Math.PI*f*t)*0.5 + lp)*Math.exp(-t*2)* (t<0.05?t/0.05:1); } });
  // jumpscare scream (original, no IP): layered metallic shriek + voice-like formant, short
  buffers.scream = buf(0.7, 1, (d, sr) => { for (let i=0;i<d.length;i++){ const t=i/sr;
    const env=Math.min(1,t*30)*Math.exp(-t*3.2);
    const a=Math.sin(2*Math.PI*(520+t*900)*t); const b=Math.sin(2*Math.PI*(820+Math.sin(t*40)*80)*t);
    const c=Math.tanh(4*Math.sin(2*Math.PI*(160+t*40)*t));
    const n=(Math.random()*2-1)*0.4; d[i]=(a*0.35+b*0.3+c*0.4+n)*env; } });
  // infrasonic thump
  buffers.thump = buf(0.55, 1, (d, sr) => { for (let i=0;i<d.length;i++){ const t=i/sr;
    d[i]=Math.sin(2*Math.PI*(32-t*20)*t)*Math.exp(-t*6) + (Math.random()*2-1)*Math.exp(-t*40)*0.3; } });
  // --- M3 story foley (original synthesis) ---
  buffers.slap = buf(0.35, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.3 * ((Math.random() * 2 - 1) - lp); d[i] = (lp * 1.6 * Math.exp(-t * 45) + Math.sin(2 * Math.PI * (140 - t * 120) * t) * Math.exp(-t * 18) * 0.9); } });
  buffers.clack = buf(0.4, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr, t2 = t - 0.16; let v = (Math.random() * 2 - 1) * Math.exp(-t * 90) * 0.9 + Math.sin(2 * Math.PI * 2300 * t) * Math.exp(-t * 60) * 0.4; if (t2 > 0) v += (Math.random() * 2 - 1) * Math.exp(-t2 * 70) * 1.0 + Math.sin(2 * Math.PI * 1700 * t2) * Math.exp(-t2 * 50) * 0.5; d[i] = v; } });
  buffers.doorBang = buf(0.9, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.08 * ((Math.random() * 2 - 1) - lp); d[i] = (lp * 3 * Math.exp(-t * 9) + Math.sin(2 * Math.PI * (75 - t * 30) * t) * Math.exp(-t * 7) + Math.sin(2 * Math.PI * 410 * t) * Math.exp(-t * 14) * 0.3); } });
  buffers.shot = buf(1.2, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.12 * ((Math.random() * 2 - 1) - lp); d[i] = Math.tanh((lp * 5 * Math.exp(-t * 6) + Math.sin(2 * Math.PI * 60 * t) * Math.exp(-t * 10) * 1.5) * 1.4) * 0.9; } });
  buffers.static = buf(1.0, 1, (d, sr) => { for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * 0.5; });
  buffers.buzz = buf(1.0, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = (Math.sign(Math.sin(2 * Math.PI * 100 * t)) * 0.18 + (Math.random() * 2 - 1) * 0.08) * (0.6 + 0.4 * Math.sin(t * 37)); } });
  buffers.ring = buf(4.0, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr, on = (t % 4) < 0.4 || ((t % 4) > 0.6 && (t % 4) < 1.0); d[i] = on ? (Math.sin(2 * Math.PI * 440 * t) + Math.sin(2 * Math.PI * 480 * t)) * 0.25 * (Math.sin(2 * Math.PI * 20 * t) > 0 ? 1 : 0.2) : 0; } });
  // --- M4 (original synthesis) ---
  // fire: low roar + random crackle pops (loop)
  buffers.fire = buf(4, 1, (d, sr) => { let lp = 0, lp2 = 0; for (let i = 0; i < d.length; i++) { const w = Math.random() * 2 - 1; lp += 0.03 * (w - lp); lp2 += 0.3 * (w - lp2); let v = lp * 3.2 + lp2 * 0.05; if (Math.random() < 0.0009) { const n = Math.floor(sr * (0.004 + Math.random() * 0.01)), a = 0.4 + Math.random() * 0.6; for (let k = 0; k < n && i + k < d.length; k++) d[i + k] += (Math.random() * 2 - 1) * a * Math.exp(-k / (n * 0.25)); } d[i] += v; } loopFade(d, sr); });
  // explosion: sub boom + debris noise
  buffers.explode = buf(3.2, 2, (d, sr, c) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.06 * ((Math.random() * 2 - 1) - lp); d[i] = Math.tanh((Math.sin(2 * Math.PI * (48 - t * 18) * t + c) * Math.exp(-t * 2.2) * 1.6 + lp * 4 * Math.exp(-t * 1.3) + (Math.random() * 2 - 1) * Math.exp(-t * 9) * 0.6) * 1.3) * 0.95; } });
  // structural collapse: long rumble with metal groans
  buffers.collapse = buf(4.5, 2, (d, sr, c) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.02 * ((Math.random() * 2 - 1) - lp); const env = Math.min(1, t * 2) * Math.exp(-t * 0.7); const groan = Math.sin(2 * Math.PI * (90 + 25 * Math.sin(t * 1.3 + c)) * t) * 0.18 * Math.exp(-t * 0.5); d[i] = (lp * 6 + groan) * env; } });
  // pistol: sharper crack than the shotgun
  buffers.pistol = buf(0.9, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.35 * ((Math.random() * 2 - 1) - lp); d[i] = Math.tanh((lp * 3 * Math.exp(-t * 14) + (Math.random() * 2 - 1) * Math.exp(-t * 60) * 1.5 + Math.sin(2 * Math.PI * 110 * t) * Math.exp(-t * 18)) * 1.6) * 0.9; } });
  buffers.dry = buf(0.12, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = (Math.random() * 2 - 1) * Math.exp(-t * 200) * 0.6 + Math.sin(2 * Math.PI * 3200 * t) * Math.exp(-t * 150) * 0.2; } });
  buffers.ricochet = buf(0.6, 1, (d, sr) => { for (let i = 0; i < d.length; i++) { const t = i / sr; d[i] = (Math.sin(2 * Math.PI * (2600 - t * 1800) * t) * 0.3 + (Math.random() * 2 - 1) * Math.exp(-t * 40) * 0.5) * Math.exp(-t * 5); } });
  buffers.powerDown = buf(2.2, 1, (d, sr) => { let ph = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; ph += 2 * Math.PI * (120 * Math.exp(-t * 1.4) + 20) / sr; d[i] = (Math.sin(ph) * 0.5 + Math.sin(ph * 2) * 0.2) * Math.exp(-t * 1.2) + (t < 0.05 ? (Math.random() * 2 - 1) * 0.6 : 0); } });
  // outside: wind (loop) and a small old engine idle (loop)
  buffers.wind = buf(6, 2, (d, sr) => { let lp = 0, g = 0.5; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.012 * ((Math.random() * 2 - 1) - lp); g = 0.55 + 0.45 * Math.sin(t * 0.9 + Math.sin(t * 0.37) * 2); d[i] = lp * 7 * g; } loopFade(d, sr); });
  buffers.engine = buf(2, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr, f = 32; lp += 0.08 * ((Math.random() * 2 - 1) - lp); const fire = Math.pow(Math.max(0, Math.sin(2 * Math.PI * f * t)), 6); d[i] = (fire * 0.8 + Math.sin(2 * Math.PI * f * 2 * t) * 0.15 + lp * 0.6) * 0.7; } loopFade(d, sr); });
  buffers.carDoor = buf(0.5, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr; lp += 0.2 * ((Math.random() * 2 - 1) - lp); d[i] = (lp * 1.4 + Math.sin(2 * Math.PI * 95 * t) * 0.8) * Math.exp(-t * 16); } });
  buffers.klaxon = buf(1.6, 1, (d, sr) => { let lp = 0; for (let i = 0; i < d.length; i++) { const t = i / sr, f = 300 + 260 * Math.min(1, (t % 1.6) / 1.2); lp += 0.25 * (Math.tanh(3 * Math.sin(2 * Math.PI * f * t)) - lp); d[i] = lp * 0.8; } loopFade(d, sr); });
}

// ---- recorded voice / story audio (game/voice/*.m4a), decoded on demand ----
const voicePending = {};
export function loadVoice(file) {
  if (buffers[file]) return Promise.resolve(buffers[file]);
  if (!audio.ready) return Promise.resolve(null);
  return voicePending[file] ||= fetch('voice/' + file).then(r => r.arrayBuffer()).then(b => ctx.decodeAudioData(b)).then(b => (buffers[file] = b)).catch(() => null);
}
// play a buffer (synth name or voice file) at an offset; opts: {loop, parent, max, ref, filter:'phone'|'megaphone'|'muffle', rate}
export function playBuf(name, vol = 1, offset = 0, opts = {}) {
  if (!audio.ready || !buffers[name]) return null;
  const s = opts.parent ? new THREE.PositionalAudio(listener) : new THREE.Audio(listener);
  s.setBuffer(buffers[name]); s.setVolume(vol); s.setLoop(!!opts.loop); if (opts.rate) s.setPlaybackRate(opts.rate);
  if (opts.parent) { s.setDistanceModel('linear'); s.setRefDistance(opts.ref ?? 2); s.setMaxDistance(opts.max ?? 60); opts.parent.add(s); }
  if (opts.filter) {
    const f = ctx.createBiquadFilter(), sh = ctx.createWaveShaper();
    if (opts.filter === 'muffle') { f.type = 'lowpass'; f.frequency.value = 700; s.setFilters([f]); }
    else { f.type = 'bandpass'; f.frequency.value = opts.filter === 'phone' ? 1500 : 1200; f.Q.value = opts.filter === 'phone' ? 0.9 : 0.6;
      const c = new Float32Array(1024); for (let i = 0; i < 1024; i++) { const x = i / 512 - 1; c[i] = Math.tanh(x * (opts.filter === 'megaphone' ? 3 : 1.6)); } sh.curve = c; s.setFilters([f, sh]); }
  }
  s.offset = Math.max(0, offset); s.onEnded = () => { s.isPlaying = false; if (opts.parent) opts.parent.remove(s); }; s.play();
  return s;
}

export function loop(name, vol, parent = null, opts = {}) {
  const s = parent ? new THREE.PositionalAudio(listener) : new THREE.Audio(listener);
  s.setBuffer(buffers[name]); s.setLoop(true); s.setVolume(vol);
  if (parent) {
    s.setDistanceModel('linear'); s.setRefDistance(opts.ref ?? 1); s.setMaxDistance(opts.max ?? 12); s.setRolloffFactor(1);
    s.panner.panningModel = 'HRTF'; parent.add(s);
  }
  if (opts.rate) s.setPlaybackRate(opts.rate);
  if (opts.autoplay !== false) s.play();
  audio.sources.push(s); return s;
}
export function oneShot(name, vol = 1, parent = null, rate = 1, max = 20) {
  if (!audio.ready) return;
  const s = parent ? new THREE.PositionalAudio(listener) : new THREE.Audio(listener);
  s.setBuffer(buffers[name]); s.setVolume(vol); s.setPlaybackRate(rate);
  if (parent) { s.setDistanceModel('linear'); s.setRefDistance(1); s.setMaxDistance(max); parent.add(s); }
  s.onEnded = () => { s.isPlaying = false; if (parent) parent.remove(s); s.disconnect(); };
  s.play(); return s;
}
