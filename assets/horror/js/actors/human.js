// Realistic story humans: MakeHuman/MPFB CC0 base meshes + our garments/beards (tools/humans), retargeted CC0
// Quaternius UAL clips, Rhubarb lip-sync (A–H/X visemes), blinks, look-at, breathing and procedural "keyed" body layers.
// Everything is evaluated from a time value (stateless), so cutscenes can be seeked / frame-stepped for capture.
import * as THREE from 'three';
import { GLTFLoader } from '../vendor/GLTFLoader.js';
import { MeshoptDecoder } from '../vendor/meshopt_decoder.module.js';
import { buildFurCards, cardMaterials } from './furCards.js';

const loader = new GLTFLoader(); loader.setMeshoptDecoder(MeshoptDecoder);
const load = url => new Promise((res, rej) => loader.load(url, res, undefined, rej));
let SHARED = null;
const BASE = new URL('../../', import.meta.url).href;   // game root (works from dev/ pages too)
export async function loadHumanShared() {
  if (SHARED) return SHARED;
  const [anims, meta, lips] = await Promise.all([
    load(BASE + 'models/anims_human.glb'), fetch(BASE + 'models/humans/humans.json').then(r => r.json()), fetch(BASE + 'voice/lipsync.json').then(r => r.json())]);
  let pel = null; anims.scene.traverse(o => { if (o.isBone && o.name === 'pelvis') pel = o; });
  SHARED = { clips: anims.animations, meta, lips, pelvisLen: pel ? pel.position.length() : 1 };
  return SHARED;
}
export const lipsFor = key => SHARED && SHARED.lips[key];

const X = new THREE.Vector3(1, 0, 0), Y = new THREE.Vector3(0, 1, 0), Z = new THREE.Vector3(0, 0, 1);
const _q = new THREE.Quaternion(), _q2 = new THREE.Quaternion(), _qp = new THREE.Quaternion(), _qr = new THREE.Quaternion(), _qri = new THREE.Quaternion();
const _v = new THREE.Vector3(), _v2 = new THREE.Vector3(), _v3 = new THREE.Vector3(), _m = new THREE.Matrix4();
const clamp01 = x => Math.max(0, Math.min(1, x));
const smooth = x => { x = clamp01(x); return x * x * (3 - 2 * x); };
const hash = n => { const s = Math.sin(n * 127.1 + 311.7) * 43758.5453; return s - Math.floor(s); };
export const FACE_KEYS = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'blinkL', 'blinkR', 'browUp', 'browInner', 'browDown', 'smile', 'squint', 'jawOpen', 'frown', 'sneer', 'wide', 'puff'];

// ---------- materials ----------
const SKIN_CHUNK = THREE.ShaderChunk.lights_physical_pars_fragment.replace(
  'vec3 irradiance = dotNL * directLight.color;',
  `float wrapNL = saturate( ( dot( geometryNormal, directLight.direction ) + 0.5 ) / 1.5 );
	vec3 irradiance = ( vec3( dotNL ) + max( vec3( 0.0 ), vec3( wrapNL - dotNL ) ) * vec3( 0.5, 0.22, 0.15 ) ) * directLight.color;`);
function skinMaterial(m, stubble) {
  const s = new THREE.MeshStandardMaterial({ map: m.map, normalMap: m.normalMap, roughnessMap: m.roughnessMap || m.metalnessMap, roughness: 1.45, metalness: 0, normalScale: new THREE.Vector2(0.8, 0.8) });
  s.name = m.name; s.color.setRGB(0.8, 0.8, 0.86);   // slightly cooler than the MH albedo
  s.onBeforeCompile = sh => {
    sh.uniforms.uStub = { value: stubble };
    sh.vertexShader = 'attribute float stub; varying float vStub; varying vec3 vBindPos;\n' + sh.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n vStub = stub; vBindPos = position;');
    sh.fragmentShader = 'uniform float uStub; varying float vStub; varying vec3 vBindPos;\n' + sh.fragmentShader
      .replace('#include <lights_physical_pars_fragment>', SKIN_CHUNK)
      .replace('#include <normal_fragment_maps>', '#include <normal_fragment_maps>\n if ( !( abs( normal.x ) < 2.0 && abs( normal.y ) < 2.0 && abs( normal.z ) < 2.0 ) ) normal = normalize( vNormal );')
      .replace('#include <dithering_fragment>', '#include <dithering_fragment>\n if ( !( gl_FragColor.r < 1e4 && gl_FragColor.g < 1e4 && gl_FragColor.b < 1e4 ) ) gl_FragColor.rgb = vec3( 0.0 ); { float lu = dot( gl_FragColor.rgb, vec3( 0.2126, 0.7152, 0.0722 ) ); gl_FragColor.rgb = mix( vec3( lu ), gl_FragColor.rgb, 0.72 ) * vec3( 0.96, 1.0, 1.05 ); } gl_FragColor.rgb = clamp( gl_FragColor.rgb, vec3( 0.0 ), vec3( 1.4 ) );')
      .replace('#include <map_fragment>', `#include <map_fragment>
        // stubble / beard shadow: dense dark dots in the beard zone, fading at the edges
        float sd = fract( sin( dot( floor( vBindPos * 2600.0 ), vec3( 12.9898, 78.233, 37.719 ) ) ) * 43758.5453 );
        float stb = vStub * uStub;
        diffuseColor.rgb *= 1.0 - min( stb, 1.0 ) * ( 0.38 + 0.42 * step( 0.5, sd ) );
        diffuseColor.rgb = mix( diffuseColor.rgb, diffuseColor.rgb * vec3( 0.86, 0.9, 1.02 ), stb );`);
  };
  s.customProgramCacheKey = () => 'skin4';
  return s;
}
// per-vertex beard-zone weight from the head landmarks (bind space, metres; char faces +Z)
function stubbleAttr(mesh, lm) {
  const g = mesh.geometry, P = g.attributes.position, n = P.count, a = new Float32Array(n), v = new THREE.Vector3();
  mesh.updateWorldMatrix(true, false);
  const my = lm.mouth[1], mz = lm.mouth[2], chin = lm.chinY, earZ = lm.earZ;
  const ss = (e0, e1, x) => { const t = Math.max(0, Math.min(1, (x - e0) / (e1 - e0))); return t * t * (3 - 2 * t); };
  for (let i = 0; i < n; i++) {
    v.fromBufferAttribute(P, i).applyMatrix4(mesh.matrixWorld);
    const ax = Math.abs(v.x), front = ss(earZ + 0.0, earZ + 0.03, v.z);
    const top = 1 - ss(my + 0.02 + 0.35 * Math.max(0, ax - 0.02), my + 0.045 + 0.35 * Math.max(0, ax - 0.02), v.y);   // cheek line rises to the sideburns
    const bot = ss(chin - 0.06, chin - 0.025, v.y);
    const lips = 1 - (1 - ss(0.022, 0.03, ax)) * (1 - ss(0.006, 0.014, Math.abs(v.y - my))) * ss(mz - 0.03, mz - 0.01, v.z);
    const neckBack = 1 - ss(earZ - 0.0, earZ - 0.04, -(v.z - earZ) + earZ);
    a[i] = Math.max(0, front * top * bot * lips);
  }
  g.setAttribute('stub', new THREE.BufferAttribute(a, 1));
}
function shellMaterial(m, col, grey, U, minA = 0, ps = 1) {
  // inner volume layers (the strand cards from furCards.js give the silhouette): procedural strand noise in metres,
  // so there are no texel blocks; coverage feathers the region border
  const s = new THREE.MeshStandardMaterial({ color: new THREE.Color(col), roughness: 0.72, metalness: 0, side: THREE.DoubleSide });
  s.name = m.name;
  s.onBeforeCompile = sh => {
    sh.uniforms.uWind = U.wind; sh.uniforms.uTime = U.time; sh.uniforms.uBob = U.bob; sh.uniforms.uGrey = { value: grey }; sh.uniforms.uMinA = { value: minA }; sh.uniforms.uPS = { value: ps };
    sh.vertexShader = 'attribute vec4 shell; varying vec2 vShell; varying vec3 vPM; uniform vec3 uWind; uniform float uTime; uniform float uBob; uniform float uPS;\n' + sh.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>
      vShell = shell.xy; float f2 = shell.x * shell.x; vec3 pm = position * uPS; vPM = pm;
      float gust = 0.6 + 0.4 * sin( uTime * 8.0 + pm.x * 70.0 + pm.y * 45.0 ) * sin( uTime * 3.1 + pm.y * 20.0 );
      transformed += uWind * gust * f2 * 0.022 / uPS;
      transformed.y -= uBob * f2 * 0.007 / uPS;`);
    sh.fragmentShader = 'varying vec2 vShell; varying vec3 vPM; uniform float uGrey; uniform float uMinA;\n' +
      'float h3( vec3 p ) { return fract( sin( dot( p, vec3( 12.9898, 78.233, 37.719 ) ) ) * 43758.5453 ); }\n' + sh.fragmentShader.replace('#include <map_fragment>', `
      vec3 q = vPM * vec3( 1400.0, 260.0, 1400.0 );          // thin vertical strands (~0.7 mm x 4 mm cells)
      float st = h3( floor( q ) ), st2 = h3( floor( q * 0.5 + 7.3 ) );
      float a = mix( st, st2, 0.35 );
      float cv = vShell.y;
      if ( cv < 0.3 + st2 * 0.45 || a * ( 0.35 + 0.65 * cv ) < vShell.x * 0.8 + uMinA * 0.6 + 0.04 ) discard;
      float gr = step( 0.8, st ) * uGrey;
      diffuseColor.rgb = mix( diffuseColor.rgb * ( 0.8 + st * 1.4 ), vec3( 0.4, 0.38, 0.36 ), gr );
      diffuseColor.rgb *= 0.3 + 0.7 * vShell.x;`);
  };
  s.customProgramCacheKey = () => 'shell4';
  return s;
}

// ---------- the human ----------
// quality tier: fur card density multiplier (main.js sets 0.45 on the low tier)
export const HQ = { card: 1 };
export class Human {
  constructor(name, gltf, scene) {
    const S = SHARED; this.name = name; this.meta = S.meta[name] || {};
    this.root = new THREE.Group(); this.root.name = 'human_' + name;
    this.model = gltf.scene; this.root.add(this.model); scene.add(this.root);
    this.U = { wind: { value: new THREE.Vector3() }, time: { value: 0 }, bob: { value: 0 } };
    this.bones = {}; this.meshes = []; const softCards = [], wet = [], furJobs = [];
    this.model.traverse(o => {
      if (o.isBone) this.bones[o.name] = o;
      if (!o.isMesh) return;
      o.castShadow = true; o.receiveShadow = true; o.frustumCulled = false;
      const m = o.material, n = (m.name || '').toLowerCase();
      if (n.endsWith('.body')) { o.material = skinMaterial(m, this.meta.stubble ?? 0.4); if (this.meta.lm) stubbleAttr(o, this.meta.lm); else o.geometry.setAttribute('stub', new THREE.BufferAttribute(new Float32Array(o.geometry.attributes.position.count), 1)); }
      else if (n.startsWith('hair_')) {
        const g = o.geometry; if (g.attributes.color) { g.setAttribute('shell', g.attributes.color); g.deleteAttribute('color'); }
        const fur = n.includes('hatfur');
        const minA = fur ? 0.15 : n.includes('beard') ? ({ stubble: 0.8, short: 0.3 }[this.meta.beard] ?? 0) : 0.05;
        const col = fur ? this.meta.furHat : (n.includes('moustache') && !this.meta.beard ? this.meta.hair : this.meta.fur), grey = fur ? 0 : this.meta.grey;
        o.material = shellMaterial(m, col, grey, this.U, minA, o.scale.x); o.castShadow = !fur;
        furJobs.push([o, n, col, grey]);
      } else if (n.includes('eyebrow') || n.includes('eyelash') || n.includes('short0')) {
        // two-pass cards: opaque core (alpha test, writes depth) + soft blended fringe (no depth write) -> no cut-out edges
        m.transparent = false; m.alphaTest = 0.6; m.depthWrite = true; m.side = THREE.DoubleSide; o.castShadow = n.includes('short0');
        if (n.includes('short0')) { m.color.set(this.meta.hair).multiplyScalar(1.6); m.roughness = 0.55; }
        if (n.includes('eyebrow')) m.color.set(this.meta.hair).multiplyScalar(0.9);
        const soft = m.clone(); soft.alphaTest = 0.02; soft.transparent = true; soft.depthWrite = false;
        soft.onBeforeCompile = sh => { sh.fragmentShader = sh.fragmentShader.replace('#include <alphatest_fragment>', 'if ( diffuseColor.a > 0.6 || diffuseColor.a < 0.02 ) discard;'); };
        soft.customProgramCacheKey = () => 'softcard';
        softCards.push([o, soft]);
      } else if (n.includes('high-poly') || n.includes('low-poly')) {
        // MH eyes: outer cornea uses the transparent part of the texture -> blend it; plus a glossy wet cornea pass
        m.transparent = true; m.depthWrite = true; m.alphaTest = 0.01; m.roughness = 0.3; m.metalness = 0; m.color.setRGB(0.92, 0.92, 0.95); o.castShadow = false; o.renderOrder = 1;
        wet.push(o);
      }
      else { m.transparent = false; if (n === 'hat_ushanka') { m.map = null; m.normalMap = null; m.color.set(this.meta.furHat).multiplyScalar(0.35); m.roughness = 1; m.side = THREE.DoubleSide; } if (n.includes('shoes')) { m.map = null; m.color.setRGB(0.03, 0.025, 0.022); m.roughness = 0.5; } }
      if (o.morphTargetDictionary) this.meshes.push(o);
      if (o.isSkinnedMesh && !this.skel) this.skel = o.skeleton;
    });
    for (const [o, soft] of softCards) { const c = o.clone(); c.material = soft; c.renderOrder = 2; c.castShadow = false; o.parent.add(c); if (o.morphTargetDictionary) this.meshes.push(c); }
    // strand cards on beards / moustaches / ushanka fur: soft, dense, wild silhouette over the shell volume
    const B = this.meta.beard;
    for (const [o, n, col, grey] of furJobs) {
      const fur = n.includes('hatfur') || n === 'hatcrown', must = n.includes('moustache');
      const o2 = n === 'hatcrown' ? { count: 2600, len: [0.007, 0.013], wid: [0.01, 0.016], out: 1.0, down: 0.2, wild: 0.3, sag: 0.04 } : fur ? { count: 3200, len: [0.009, 0.017], wid: [0.009, 0.014], out: 1.0, down: 0.3, wild: 0.32, sag: 0.06, edge: true }
        : must ? { count: B ? 260 : 160, len: [0.012, 0.024], wid: [0.006, 0.011], out: 0.35, down: 0.9, wild: 0.35, sag: 0.12 }
        : B === 'full' ? { count: 3200, len: [0.03, 0.07], wid: [0.01, 0.017], out: 0.6, down: 0.75, wild: 0.55, sag: 0.16, edge: true }
        : B === 'short' ? { count: 700, len: [0.01, 0.02], wid: [0.006, 0.01], out: 0.8, down: 0.5, wild: 0.4, sag: 0.05 } : null;
      if (!o2) continue;
      if (n === 'hatcrown') { o.geometry.computeBoundingBox(); const bb = o.geometry.boundingBox, cc = bb.getCenter(new THREE.Vector3()); cc.y = bb.min.y + (bb.max.y - bb.min.y) * 0.3; o2.center = cc; }
      o2.ps = o.scale.x; o2.seed = 13 + this.name.length * 7 + (fur ? 3 : must ? 5 : 1);
      if (HQ.card < 1) o2.count = Math.round(o2.count * HQ.card);
      const g = buildFurCards(o, o2); if (!g) continue;
      const [core, soft] = cardMaterials(new THREE.Color(col).multiplyScalar(fur ? 0.72 : 1), grey, this.U);
      for (const [mat, ro] of [[core, 0], [soft, 2]]) {
        const c = new THREE.SkinnedMesh(g, mat); c.name = o.name + '_cards'; c.position.copy(o.position); c.quaternion.copy(o.quaternion); c.scale.copy(o.scale);
        c.frustumCulled = false; c.castShadow = !fur && ro === 0; c.renderOrder = ro; c.bind(o.skeleton, o.bindMatrix);
        if (o.morphTargetDictionary) { c.morphTargetDictionary = o.morphTargetDictionary; c.morphTargetInfluences = new Array(o.morphTargetInfluences.length).fill(0); this.meshes.push(c); }
        o.parent.add(c);
      }
    }
    for (const o of wet) {   // wet specular shell: same skinned geometry, glossy clear coat, nearly invisible except highlights
      const c = o.clone(); c.material = new THREE.MeshPhysicalMaterial({ color: 0x000000, roughness: 0.03, metalness: 0, transparent: true, blending: THREE.AdditiveBlending, depthWrite: false,
        clearcoat: 1, clearcoatRoughness: 0.02, specularIntensity: 1, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2 });
      c.renderOrder = 3; c.castShadow = false; o.parent.add(c);
    }
    // rest (bind) char-space rotations for look-at
    this.bindQ = {};
    if (this.skel) this.skel.bones.forEach((b, i) => { _m.copy(this.skel.boneInverses[i]).invert(); const q = new THREE.Quaternion(); _m.decompose(_v, q, _v2); this.bindQ[b.name] = q; });
    this.restQ = {}; this.restP = {}; for (const k in this.bones) { this.restQ[k] = this.bones[k].quaternion.clone(); this.restP[k] = this.bones[k].position.clone(); }
    // clips: rotation tracks + scaled pelvis translation
    const pel = this.bones.pelvis, ps = pel ? pel.position.length() / S.pelvisLen : 1;
    this.mixer = new THREE.AnimationMixer(this.model); this.actions = {};
    for (const c of S.clips) {
      const tracks = [];
      for (const t of c.tracks) {
        if (t.name.endsWith('.scale')) continue;
        if (t.name.endsWith('.position')) { if (!t.name.startsWith('pelvis.')) continue; const tt = t.clone(); for (let i = 0; i < tt.values.length; i++) tt.values[i] *= ps; tracks.push(tt); continue; }
        tracks.push(t);
      }
      const clip = new THREE.AnimationClip(c.name, c.duration, tracks);
      const a = this.mixer.clipAction(clip); a.play(); a.setEffectiveWeight(0); a.enabled = true; this.actions[c.name] = a;
    }
    this.order = []; const walk = b => { this.order.push(b); b.children.forEach(c => c.isBone && walk(c)); };
    if (this.bones.Root) walk(this.bones.Root);
    this.face = {}; this.fx = {}; this.look = null; this.lookW = 1; this.talk = []; this.props = [];
    this.phase = hash(name.length * 3.1 + name.charCodeAt(0)) * 10;
    this.mouthOpen = 0;
  }
  static async create(name, scene) { await loadHumanShared(); const g = await load(BASE + `models/humans/${name}.gltf`); return new Human(name, g, scene); }
  place(x, y, z, yaw) { this.root.position.set(x, y, z); this.root.rotation.set(0, yaw, 0); return this; }
  // segs: [{t, clip, loop=true, speed=1, fade=0.35, off=0}] — evaluated at time t (no mixer state).
  evalClips(segs, t) {
    for (const k in this.actions) this.actions[k].setEffectiveWeight(0);
    let i = -1; for (let k = 0; k < segs.length; k++) if (segs[k].t <= t) i = k;
    if (i < 0) i = 0;
    const set = (s, w) => {
      const a = this.actions[s.clip]; if (!a) return; const d = a.getClip().duration;
      let tt = (t - s.t) * (s.speed ?? 1) + (s.off ?? 0); tt = (s.loop ?? true) ? ((tt % d) + d) % d : Math.max(0, Math.min(d - 0.001, tt));
      a.time = tt; a.setEffectiveWeight(a.getEffectiveWeight() + w);
    };
    const cur = segs[i], f = cur.fade ?? 0.35, w = i > 0 && f > 0 ? smooth((t - cur.t) / f) : 1;
    if (w < 1 && i > 0) set(segs[i - 1], 1 - w);
    set(cur, w);
  }
  // add a char-space rotation (axis in X=left, Y=up, Z=forward) to a bone for this frame
  add(bone, axis, ang) { if (!ang || !this.bones[bone]) return; const q = (this.acc[bone] ||= new THREE.Quaternion()); q.premultiply(_q.setFromAxisAngle(axis, ang)); }
  addQ(bone, q) { if (!this.bones[bone]) return; const a = (this.acc[bone] ||= new THREE.Quaternion()); a.premultiply(q); }
  // aim a bone's direction (bone->child) toward a world point, partially (w)
  aim(bone, child, target, w) {
    const b = this.bones[bone], c = this.bones[child]; if (!b || !c || w <= 0) return;
    b.getWorldPosition(_v); c.getWorldPosition(_v2); const cur = _v2.sub(_v).normalize(); const want = _v3.copy(target).sub(_v).normalize();
    _q.setFromUnitVectors(cur, want); _q2.identity().slerp(_q, w);
    this._applyWorld(b, _q2);
  }
  _applyWorld(b, qWorld) { b.parent.getWorldQuaternion(_qp); _q.copy(_qp).invert().multiply(qWorld).multiply(_qp); b.quaternion.premultiply(_q); b.updateMatrixWorld(true); }
  worldPos(bone, out = new THREE.Vector3()) { return this.bones[bone].getWorldPosition(out); }
  headPos(out = new THREE.Vector3()) { this.bones.head.getWorldPosition(out); return out.add(_v.set(0, 0.07, 0.06).applyQuaternion(this.root.quaternion)); }
  mouthPos(out = new THREE.Vector3()) { this.bones.head.getWorldPosition(out); return out.add(_v.set(0, 0.0, 0.11).applyQuaternion(this.root.quaternion)); }
  // char-space head direction now vs. bind
  _charDir(bone, out) { this.bones[bone].getWorldQuaternion(_q); this.model.getWorldQuaternion(_q2); _q.premultiply(_q2.invert()).multiply(_qri.copy(this.bindQ[bone]).invert()); return out.set(0, 0, 1).applyQuaternion(_q); }
  _lookRot(bone, target, frac, maxYaw, maxPitch) {
    const fwd = this._charDir(bone, _v3.set(0, 0, 0)).clone();
    this.bones[bone].getWorldPosition(_v); this.model.getWorldQuaternion(_q2); const d = _v2.copy(target).sub(_v).applyQuaternion(_q2.invert()).normalize();
    // clamp in yaw/pitch relative to the body
    let yaw = Math.atan2(d.x, d.z), pitch = Math.asin(Math.max(-1, Math.min(1, d.y)));
    yaw = Math.max(-maxYaw, Math.min(maxYaw, yaw)); pitch = Math.max(-maxPitch, Math.min(maxPitch, pitch));
    d.set(Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch));
    _q.setFromUnitVectors(fwd, d); return new THREE.Quaternion().slerp(_q, frac);
  }
  update(t, dt = 1 / 60) {
    this.t = t; this.acc = {};
    for (const k in this.bones) { this.bones[k].quaternion.copy(this.restQ[k]); this.bones[k].position.copy(this.restP[k]); }
    // bones were reset to rest above; three's PropertyMixer skips writing when the pose equals last frame's,
    // so invalidate its previous-frame slots or a held/paused pose would stay at rest (the 'A-pose' bug)
    for (const pm of this.mixer._bindings) { const st = pm.valueSize; pm.buffer.fill(NaN, st, st * 3); }
    this.mixer.update(0);
    this.root.updateMatrixWorld(true);
    const fx = this.fx, F = {}; for (const k of FACE_KEYS) F[k] = this.face[k] || 0;
    // breathing + idle life
    const br = Math.sin((t + this.phase) * Math.PI * 2 / 4.2);
    this.add('spine_02', X, -0.018 * br); this.add('spine_03', X, -0.012 * br);
    this.add('clavicle_l', Z, 0.012 * br); this.add('clavicle_r', Z, -0.012 * br);
    if (fx.sway) { const s = Math.sin((t + this.phase) * 0.55); this.add('pelvis', Z, 0.025 * s * fx.sway); this.add('spine_02', Z, -0.02 * s * fx.sway); this.add('head', Z, -0.012 * s * fx.sway); }
    for (const k in fx) if (FX[k] && fx[k] > 0.001) FX[k](this, fx[k], t, F);
    // lip sync (stateless: cue lookup + 70 ms cross-fade)
    let open = 0;
    for (const L of this.talk) {
      const cues = L.cues; if (!cues || t < L.t0) continue; const tt = t - L.t0; if (tt > cues[cues.length - 1][0] + 0.3) continue;
      let i = 0; while (i + 1 < cues.length && cues[i + 1][0] <= tt) i++;
      const w = smooth((tt - cues[i][0]) / 0.07), amp = L.amp ?? 1;
      const addShape = (s, k) => { if (s === 'X' || !s) return; F[s] += k * amp; if (s === 'D') F.jawOpen += 0.25 * k * amp; if (s === 'C' || s === 'E') F.jawOpen += 0.1 * k * amp; };
      addShape(cues[i][1], w); if (i > 0) addShape(cues[i - 1][1], 1 - w);
      const sh = cues[i][1]; open += ({ A: 0, B: 0.25, C: 0.5, D: 1, E: 0.6, F: 0.35, G: 0.2, H: 0.45, X: 0 }[sh] ?? 0) * w;
    }
    this.mouthOpen = open;
    // blink: per-character jittered rhythm + extra blinks on demand
    const per = 3.4 + hash(this.phase) * 1.4, k = Math.floor((t + this.phase) / per), bs = k * per + hash(k + this.phase) * (per - 0.4);
    const bt = (t + this.phase - bs) / 0.17; const blink = bt > 0 && bt < 1 ? Math.sin(bt * Math.PI) : 0;
    F.blinkL = Math.min(1, F.blinkL + blink); F.blinkR = Math.min(1, F.blinkR + blink);
    // apply body layer in hierarchy order
    for (const b of this.order) { const q = this.acc[b.name]; if (!q) continue; this.model.getWorldQuaternion(_qr); _q2.copy(_qr).multiply(q).multiply(_qri.copy(_qr).invert()); this._applyWorld(b, _q2); }
    // arm aims (reach / point / eat / gun): upper arm then fore arm toward world targets
    const aims = [...(this._aims || []), ...(this.reach || []).map(r => [r.arm, r.target, r.w, r.bend ?? 0.25])]; this._aims = [];
    for (const [arm, tg, w, bend] of aims) {
      if (w <= 0.001) continue; const s = arm === 'l' ? '_l' : '_r';
      if (bend && bend.isVector3) { this.aim('upperarm' + s, 'lowerarm' + s, bend, w); this.aim('lowerarm' + s, 'hand' + s, tg, w); continue; }   // explicit elbow point
      this.aim('upperarm' + s, 'lowerarm' + s, tg, w);
      if (bend > 0) { this.worldPos('upperarm' + s, _v); const mid = _v.lerp(tg, 0.5).add(_v2.set(0, -bend * 0.25, 0)); this.aim('upperarm' + s, 'lowerarm' + s, mid, w * 0.35); }
      this.aim('lowerarm' + s, 'hand' + s, tg, w);
    }
    // look-at (neck + head, then eyes)
    if (this.look && this.lookW > 0) {
      const w = this.lookW;
      const qn = this._lookRot('neck_01', this.look, 0.35 * w, 1.1, 0.6); this.model.getWorldQuaternion(_qr); this._applyWorld(this.bones.neck_01, _q2.copy(_qr).multiply(qn).multiply(_qri.copy(_qr).invert()));
      const qh = this._lookRot('head', this.look, 0.6 * w, 1.2, 0.6); this._applyWorld(this.bones.head, _q2.copy(_qr).multiply(qh).multiply(_qri.copy(_qr).invert()));
    }
    {   // eyes: follow the look target (or straight ahead) with stateless micro-saccades
      this.model.getWorldQuaternion(_qr);
      const sk = Math.floor((t + this.phase) / 0.9), sj = hash(sk * 1.7 + this.phase), sk2 = hash(sk * 3.1 + 2 + this.phase);
      const tgt = this.look ? _v3.copy(this.look) : this.headPos(_v3).add(_v.set(0, 0, 3).applyQuaternion(this.root.quaternion));
      const head = this.headPos(new THREE.Vector3()), dist = tgt.distanceTo(head);
      tgt.add(_v.set((sj - 0.5) * 0.06 * dist, (sk2 - 0.5) * 0.035 * dist, 0).applyQuaternion(this.root.quaternion));
      const T = tgt.clone();
      for (const e of ['eye_l', 'eye_r']) if (this.bones[e] && this.bindQ[e]) { const qe = this._lookRot(e, T, 1.0, 0.45, 0.35); this._applyWorld(this.bones[e], _q2.copy(_qr).multiply(qe).multiply(_qri.copy(_qr).invert())); }
    }
    // morphs
    for (const m of this.meshes) { const d = m.morphTargetDictionary, inf = m.morphTargetInfluences; for (const key in d) inf[d[key]] = Math.max(0, Math.min(1.2, F[key] || 0)); }
    this.U.time.value = t; this.U.bob.value = open + (F.jawOpen || 0) * 0.6;
    for (const p of this.props) p.update && p.update(this, t);
  }
  attach(obj, bone, pos = [0, 0, 0], rot = [0, 0, 0]) { const b = this.bones[bone]; b.add(obj); obj.position.set(...pos); obj.rotation.set(...rot); return obj; }
}

// ---------- procedural "keyed" layers (char space: X = left, Y = up, Z = forward; +X rot = bend forward) ----------
const wave = (t, hz, ph = 0) => Math.sin((t * hz + ph) * Math.PI * 2);
export const FX = {
  // seated belly laugh: lean back, shoulders bounce, head back
  laugh(h, w, t, F) {
    const b = 0.5 + 0.5 * wave(t, 4.6), b2 = wave(t, 2.3, 0.2);
    h.add('spine_01', X, -0.08 * w + 0.03 * w * b2); h.add('spine_03', X, 0.05 * w * b);
    h.add('clavicle_l', Z, 0.09 * w * b); h.add('clavicle_r', Z, -0.09 * w * b);
    h.add('head', X, -0.16 * w + 0.05 * w * b2); h.add('neck_01', X, -0.05 * w);
    F.smile += 1.0 * w; F.jawOpen += (0.45 + 0.25 * b) * w; F.squint += 0.75 * w; F.browUp += 0.25 * w; F.E += 0.25 * w * b;
  },
  // right hand slaps the table (phase-driven: fx.slapT = time of impact list)
  slap(h, w, t) {
    let v = 0; for (const ti of h.slapTimes || []) { const d = t - ti; if (d > -0.35 && d < 0) v = Math.max(v, smooth((d + 0.35) / 0.25)); if (d >= 0 && d < 0.25) v = Math.max(v, 0.15 * (1 - d / 0.25)); }
    v *= w; const hit = (h.slapTimes || []).some(ti => t - ti >= 0 && t - ti < 0.12);
    h.add('upperarm_r', X, -0.55 * v); h.add('upperarm_r', Z, -0.35 * v); h.add('lowerarm_r', X, -0.9 * v);
    if (hit) { h.add('spine_03', X, 0.05 * w); h.add('head', X, 0.06 * w); }
  },
  // talking hands (seated or standing)
  gesture(h, w, t) {
    const a = wave(t, 0.9, h.phase), b = wave(t, 1.37, h.phase * 0.7);
    h.add('upperarm_r', X, -0.18 * w * (0.6 + 0.4 * a)); h.add('lowerarm_r', X, -0.35 * w * (0.5 + 0.5 * b)); h.add('lowerarm_r', Y, 0.25 * w * a);
    h.add('upperarm_l', X, -0.1 * w * (0.6 + 0.4 * b)); h.add('lowerarm_l', X, -0.25 * w * (0.5 + 0.5 * a));
    h.add('hand_r', X, 0.25 * w * b); h.add('head', Y, 0.06 * w * a); h.add('head', X, 0.04 * w * b);
  },
  eat(h, w, t) { (h._aims ||= []).push(['r', h.mouthPos(new THREE.Vector3()).add(new THREE.Vector3(0, -0.06, 0)), w * 0.9, 0.5]); h.add('head', X, 0.08 * w); },
  pointEye(h, w) { const e = h.headPos(new THREE.Vector3()).add(new THREE.Vector3(-0.05, -0.02, 0.18).applyQuaternion(h.root.quaternion)); (h._aims ||= []).push(['r', e, w * 0.85, 0.6]); },
  torchUp(h, w) { const s = h.worldPos('upperarm_r').add(new THREE.Vector3(0.1, 0.12, 1.0).applyQuaternion(h.root.quaternion)); (h._aims ||= []).push(['r', s, w, 0]); },
  aimGun(h, w) { const s = h.worldPos('upperarm_r').add(new THREE.Vector3(0.25, 0.05, 1.0).applyQuaternion(h.root.quaternion)); (h._aims ||= []).push(['r', s, w, 0.1]); const s2 = h.worldPos('upperarm_l').add(new THREE.Vector3(-0.1, -0.05, 0.9).applyQuaternion(h.root.quaternion)); (h._aims ||= []).push(['l', s2, w * 0.8, 0.3]); },
  nod(h, w, t) { h.add('head', X, 0.12 * w * (0.5 + 0.5 * wave(t, 1.6))); },
  leanIn(h, w) { h.add('spine_01', X, 0.12 * w); h.add('spine_03', X, 0.08 * w); h.add('head', X, -0.1 * w); },
  armsOpen(h, w, t, F) {
    h.add('upperarm_l', Z, 0.95 * w); h.add('upperarm_l', X, -0.45 * w); h.add('upperarm_r', Z, -0.95 * w); h.add('upperarm_r', X, -0.45 * w);
    h.add('lowerarm_l', X, -0.35 * w); h.add('lowerarm_r', X, -0.35 * w); h.add('spine_03', X, -0.08 * w); h.add('head', X, -0.08 * w);
    F.smile += 0.8 * w; F.browUp += 0.5 * w;
  },
  hug(h, w, t) {
    h.add('upperarm_l', X, -1.2 * w); h.add('upperarm_l', Y, -0.55 * w); h.add('lowerarm_l', Y, -1.25 * w);
    h.add('upperarm_r', X, -1.2 * w); h.add('upperarm_r', Y, 0.55 * w); h.add('lowerarm_r', Y, 1.25 * w);
    h.add('spine_01', X, 0.08 * w); h.add('head', Y, -0.5 * w); h.add('head', Z, -0.12 * w);
    const pat = (h.patTimes || []).reduce((v, ti) => { const d = t - ti; return d > 0 && d < 0.3 ? Math.max(v, Math.sin(d / 0.3 * Math.PI)) : v; }, 0);
    h.add('lowerarm_r', Y, -0.35 * pat * w);
  },
  // hero pose: chest out, chin up, left fist on hip, right hand on the planted shotgun muzzle
  power(h, w, t, F) {
    h.add('spine_01', X, -0.07 * w); h.add('spine_02', X, -0.06 * w); h.add('spine_03', X, -0.16 * w); h.add('neck_01', X, -0.06 * w); h.add('head', X, -0.22 * w);
    h.add('clavicle_l', Y, 0.16 * w); h.add('clavicle_r', Y, -0.16 * w);   // shoulders back, chest out
    // arms are placed by world-space reach targets from the story (fist on the hip, shotgun on the shoulder)
    h.add('thigh_l', Z, 0.1 * w); h.add('thigh_r', Z, -0.1 * w); h.add('calf_l', Z, -0.04 * w); h.add('calf_r', Z, 0.04 * w);
    F.smile += 0.85 * w; F.browUp += 0.15 * w; F.squint += 0.25 * w;
  },
  // slow proud nod during the hero hold
  proudNod(h, w, t) { const p = (t % 2.6) / 2.6, v = p < 0.6 ? Math.sin(p / 0.6 * Math.PI) : 0; h.add('head', X, 0.22 * w * v); },
  shrug(h, w, t, F) { h.add('clavicle_l', Z, 0.2 * w); h.add('clavicle_r', Z, -0.2 * w); h.add('lowerarm_l', X, -0.5 * w); h.add('lowerarm_r', X, -0.5 * w); h.add('lowerarm_l', Y, 0.5 * w); h.add('lowerarm_r', Y, -0.5 * w); h.add('head', Z, 0.12 * w); F.browUp += 0.6 * w; },
  fist(h, w, t) { // fist on desk / table slam: arm drops with the impact time h.fistT
    const d = t - (h.fistT ?? -9); let v = d > -0.4 && d < 0 ? smooth((d + 0.4) / 0.3) : d >= 0 && d < 0.5 ? 0.25 * (1 - d / 0.5) : 0; v *= w;
    h.add('upperarm_r', X, -1.0 * v); h.add('lowerarm_r', X, -1.1 * v); h.add('spine_01', X, 0.1 * w); if (d >= 0 && d < 0.12) h.add('spine_03', X, 0.06);
  },
  wave(h, w, t) { h.add('upperarm_r', Z, -1.25 * w); h.add('upperarm_r', X, -0.4 * w); h.add('lowerarm_r', X, -1.2 * w); h.add('lowerarm_r', Y, 0.4 * w * wave(t, 1.8)); },
  angry(h, w, t, F) { F.browDown += 1 * w; F.frown += 0.5 * w; F.sneer += 0.4 * w; F.squint += 0.4 * w; h.add('spine_01', X, 0.1 * w); h.add('head', X, -0.05 * w); },
  grin(h, w, t, F) { F.smile += 0.9 * w; F.squint += 0.35 * w; F.browUp += 0.15 * w; },
  surprised(h, w, t, F) { F.browUp += 0.9 * w; F.wide += 0.7 * w; F.jawOpen += 0.15 * w; },
  whisper(h, w, t, F) { F.browInner += 0.6 * w; h.add('spine_01', X, 0.1 * w); h.add('head', X, 0.08 * w); },
};
