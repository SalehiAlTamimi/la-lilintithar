// Modular kit: collects primitive pieces per material and merges them into few draw calls.
// Also builds the walls / floors / ceilings / stairs / windows of the layout grid,
// and produces 2D collision segments shared by player physics, minimap and (later) robot AI.
import * as THREE from 'three';
import { mergeGeometries } from '../vendor/BufferGeometryUtils.js';
import { MAP, COLS, ROWS, STAIRS, UPPER, cellAt, walkable, ceilOf, baseHeight, edgeHeight, elevated, heightAt } from './factoryLayout.js';
import { CELL } from '../config.js';
import { wear, dirty, ensureUV2 } from './wear.js';
import { grunge } from './grunge.js';

const loader = new THREE.TextureLoader();
export const loadingManager = THREE.DefaultLoadingManager;
function tx(name, srgb = true) {
  const t = loader.load('tex/' + name);
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  return t;
}
function pbr(base, opt = {}) {
  return dirty(new THREE.MeshStandardMaterial({
    map: tx(base + '_c.jpg'), normalMap: tx(base + '_n.jpg', false), roughnessMap: tx(base + '_r.jpg', false),
    normalScale: new THREE.Vector2(opt.ns ?? 0.8, opt.ns ?? 0.8), roughness: opt.rough ?? 1, metalness: opt.metal ?? 0,
    color: opt.color ?? 0xffffff, vertexColors: true,
  }), { ao: opt.ao ?? 0.85, rough: opt.rough ?? 1, metal: opt.metal ?? 0 });
}

export function makeMaterials() {
  const solid = (color, opt = {}) => {
    const def = { color, roughness: opt.rough ?? 0.92, metalness: opt.metal ?? 0, vertexColors: true, roughnessMap: opt.roughnessMap ?? wear.r };
    if (opt.map) def.map = opt.map;
    if (opt.normalMap) def.normalMap = opt.normalMap;
    return dirty(new THREE.MeshStandardMaterial(def), { ao: opt.ao ?? 0.8, rough: opt.rough ?? 0.92, metal: opt.metal ?? 0 });
  };
  const G = (m, preset, o) => grunge(m, preset, o);
  return {
    // Colour maps are already dirtied/darkened; cold grey tints (no beige), plus the shared grunge layer.
    wall:  G(pbr('wall',  { color: 0x9ea2a6, ao: 0.9 }), 'wall'),
    corr:  G(pbr('corr',  { color: 0x8e9498, metal: 0.28, rough: 1, ao: 0.85 }), 'wall', { rust: 0.45 }),
    floor: G(pbr('floor', { color: 0x8e9092, ns: 0.55, ao: 0.95 }), 'floor'),
    tile:  G(pbr('tile',  { color: 0x8a8a86, ns: 0.4, rough: 1, ao: 1.0 }), 'floor', { oil: 0.3 }),
    plate: G(pbr('plate', { color: 0x8a9094, metal: 0.28, rough: 1, ao: 0.85 }), 'floor', { rust: 0.3 }),
    rust:  G(pbr('rust',  { color: 0xa08070, metal: 0.18, rough: 1, ao: 0.7 }), 'wall', { rust: 0.5 }),
    ceil:  pbr('wall',  { color: 0x5a5c60, ao: 1.0 }),
    metal: G(solid(0x3e4246, { rough: 0.88, metal: 0.32 }), 'wall', { rust: 0.4, scale: 0.5 }),
    dark:  G(solid(0x1a1c1f, { rough: 0.94, metal: 0.18 }), 'wall', { scale: 0.5 }),
    paint: G(solid(0x2a3a34, { rough: 0.94, metal: 0.08 }), 'wall', { rust: 0.5, scale: 0.5 }), // chipped soviet green
    wood:  dirty(new THREE.MeshStandardMaterial({
      map: wear.woodC, normalMap: wear.woodN, roughnessMap: wear.woodR,
      normalScale: new THREE.Vector2(0.55, 0.55),
      color: 0xd4c6b0, roughness: 1, metalness: 0, vertexColors: true,
    }), { ao: 0.45, rough: 1, metal: 0 }),
    tray:  solid(0x5a5854, { rough: 0.96, metal: 0.12, map: tx('plate_c.jpg'), roughnessMap: tx('plate_r.jpg', false) }),
    food:  solid(0x5a523c, { rough: 1, metal: 0, ao: 0.5 }),
    plastic: solid(0x24221e, { rough: 0.92, metal: 0 }),
    yellow: solid(0x6a5414, { rough: 0.92, metal: 0.12 }),
    ember: dirty(new THREE.MeshStandardMaterial({ color: 0x200400, emissive: 0xff3a08, emissiveIntensity: 0.6, roughness: 0.95, vertexColors: true }), { ao: 0.4, rough: 0.95, metal: 0 }),
    hazard: dirty(new THREE.MeshStandardMaterial({ map: hazardTex(), roughness: 0.95, metalness: 0.12, vertexColors: true, roughnessMap: wear.r }), { ao: 0.75, rough: 0.95, metal: 0.12 }),
  };
}

function hazardTex() {
  const c = document.createElement('canvas'); c.width = c.height = 128; const g = c.getContext('2d');
  g.fillStyle = '#7a6416'; g.fillRect(0, 0, 128, 128); g.fillStyle = '#141414';
  for (let i = -128; i < 256; i += 64) { g.beginPath(); g.moveTo(i, 0); g.lineTo(i + 32, 0); g.lineTo(i + 160, 128); g.lineTo(i + 128, 128); g.fill(); }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; return t;
}

// ---- Collector -------------------------------------------------------------
const _m = new THREE.Matrix4(), _q = new THREE.Quaternion(), _e = new THREE.Euler(), _s = new THREE.Vector3(1, 1, 1), _p = new THREE.Vector3();
export class Kit {
  constructor(mats) { this.mats = mats; this.buckets = new Map(); this.colliders = []; }
  _add(matName, geo, x, y, z, rx = 0, ry = 0, rz = 0, uvScale = 2, ao = null) {
    geo = geo.index ? geo.toNonIndexed() : geo;
    _e.set(rx, ry, rz); _q.setFromEuler(_e); _p.set(x, y, z); _m.compose(_p, _q, _s); geo.applyMatrix4(_m);
    worldUV(geo, uvScale); vertexAO(geo, ao); ensureUV2(geo);
    if (!this.buckets.has(matName)) this.buckets.set(matName, []);
    this.buckets.get(matName).push(geo);
    return geo;
  }
  box(mat, w, h, d, x, y, z, ry = 0, o = {}) {
    const seg = o.ao ? Math.max(1, Math.ceil(h / 0.6)) : 1;
    this._add(mat, new THREE.BoxGeometry(w, h, d, 1, seg, 1), x, y, z, o.rx || 0, ry, o.rz || 0, o.uv ?? 2, o.ao);
    if (o.collide) this.collide(x, z, w, d, ry);
  }
  cyl(mat, r, len, x, y, z, axis = 'y', o = {}) {
    const g = new THREE.CylinderGeometry(o.r2 ?? r, r, len, o.seg ?? 12, 1, o.open ?? false);
    const rx = axis === 'z' ? Math.PI / 2 : 0, rz = axis === 'x' ? Math.PI / 2 : 0;
    this._add(mat, g, x, y, z, rx, o.ry || 0, rz, o.uv ?? 1, null);
    if (o.collide) this.collide(x, z, r * 2, r * 2, 0);
  }
  plane(mat, w, d, x, y, z, up = true, uv = 2) {
    const g = new THREE.PlaneGeometry(w, d); this._add(mat, g, x, y, z, up ? -Math.PI / 2 : Math.PI / 2, 0, 0, uv, null);
  }
  solo(mat, w, h, d, x, y, z, uv = 2) { // a standalone (animatable) box with the same world-UV/AO treatment
    const geo = new THREE.BoxGeometry(w, h, d).toNonIndexed(); geo.translate(x, y, z); worldUV(geo, uv); vertexAO(geo, null); ensureUV2(geo);
    const m = new THREE.Mesh(geo, this.mats[mat]); m.castShadow = m.receiveShadow = true; return m;
  }
  collide(x, z, w, d, ry = 0) { // axis-aligned box collider (ry snapped to 90°)
    const swap = Math.abs(Math.sin(ry)) > 0.7; const hw = (swap ? d : w) / 2, hd = (swap ? w : d) / 2;
    this.colliders.push({ minX: x - hw, maxX: x + hw, minZ: z - hd, maxZ: z + hd });
  }
  build(scene) {
    const out = [];
    for (const [name, geos] of this.buckets) {
      const merged = mergeGeometries(geos, false); geos.forEach(g => g.dispose());
      const mesh = new THREE.Mesh(merged, this.mats[name]); mesh.castShadow = true; mesh.receiveShadow = true;
      mesh.name = 'kit_' + name; mesh.matrixAutoUpdate = false; mesh.updateMatrix(); scene.add(mesh); out.push(mesh);
    }
    this.buckets.clear(); return out;
  }
}

function worldUV(geo, s) {
  const p = geo.attributes.position, n = geo.attributes.normal, uv = new Float32Array(p.count * 2);
  for (let i = 0; i < p.count; i++) {
    const ax = Math.abs(n.getX(i)), ay = Math.abs(n.getY(i)), az = Math.abs(n.getZ(i));
    let u, v;
    if (ay >= ax && ay >= az) { u = p.getX(i); v = p.getZ(i); } else if (ax >= az) { u = p.getZ(i); v = p.getY(i); } else { u = p.getX(i); v = p.getY(i); }
    uv[i * 2] = u / s; uv[i * 2 + 1] = v / s;
  }
  geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
}
// Fake ambient occlusion baked into vertex colours: darker near floor and ceiling.
function vertexAO(geo, ao) {
  const p = geo.attributes.position, col = new Float32Array(p.count * 3);
  for (let i = 0; i < p.count; i++) {
    let k = 0.78;
    if (ao) { const y = p.getY(i); k = 0.16 + 0.68 * smooth(ao[0], ao[0] + 1.6, y); k *= 1 - 0.6 * smooth(ao[1] - 2, ao[1], y); }
    col[i * 3] = col[i * 3 + 1] = col[i * 3 + 2] = k;
  }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3));
}
const smooth = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// ---- Layout → shell geometry + collision -----------------------------------
const isGround = ch => ch === 'H' || ch === 'B';
export function buildShell(kit, scene) {
  const edges = [];
  const N = [0, -1, 'N', 'S'], S = [0, 1, 'S', 'N'], E = [1, 0, 'E', 'W'], W = [-1, 0, 'W', 'E'];
  for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
    const ch = cellAt(c, r); if (!walkable(ch)) continue;
    for (const [dc, dr, side, oside] of [N, S, E, W]) {
      const nc = c + dc, nr = r + dr, nch = cellAt(nc, nr), both = walkable(nch);
      if (both && (dc < 0 || dr < 0)) continue; // handled from the other cell
      const axis = dr !== 0 ? 'x' : 'z';
      const fixed = dr !== 0 ? (dr > 0 ? (r + 1) : r) * CELL : (dc > 0 ? (c + 1) : c) * CELL;
      const from = (axis === 'x' ? c : r) * CELL, to = from + CELL;
      const base = { axis, fixed, from, to, side, cell: ch, ncell: nch, c, r, nc, nr };
      if (!both) { edges.push({ ...base, kind: nch === 'X' ? 'door' : 'wall', yb: 0, yt: ceilOf(ch) }); continue; }
      const yt = Math.max(ceilOf(ch), ceilOf(nch));
      const h1 = edgeHeight(c, r, side), h2 = edgeHeight(nc, nr, oside);
      const pair = ch + nch;
      if (h1 === null || h2 === null || Math.abs(h1 - h2) > 0.3) {
        let kind = 'wall';
        if (pair === 'RH' || pair === 'HR') kind = 'window';
        else if ((isGround(ch) && (nch === 'c' || nch === 's')) || (isGround(nch) && (ch === 'c' || ch === 's'))) kind = 'rail';
        edges.push({ ...base, kind, yb: 0, yt });
      } else if (pair === 'Rc' || pair === 'cR') {
        edges.push({ ...base, kind: 'doorway', yb: 0, yt });
      } else if (Math.abs(ceilOf(ch) - ceilOf(nch)) > 0.05) {
        edges.push({ ...base, kind: 'header', yb: Math.min(ceilOf(ch), ceilOf(nch)), yt, open: true });
      }
    }
  }
  const T = 0.3, windows = [], fenceGeos = [];
  for (const e of edges) {
    const len = e.to - e.from, mid = (e.from + e.to) / 2;
    const mat = (isGround(e.cell) || isGround(e.ncell) || e.cell === 'c' || e.cell === 's') ? 'corr' : 'wall';
    const aoF = elevated(e.cell) && e.kind !== 'window' ? UPPER : 0;
    const put = (yb, yt, m = mat, a = e.from, b = e.to) => {
      const h = yt - yb, y = (yb + yt) / 2, l = b - a, md = (a + b) / 2, ext = (a === e.from ? T / 2 : 0) + (b === e.to ? T / 2 : 0), off = ((b === e.to ? T / 2 : 0) - (a === e.from ? T / 2 : 0)) / 2;
      if (e.axis === 'x') kit.box(m, l + ext, h, T, md + off, y, e.fixed, 0, { ao: [aoF, e.yt], uv: 3 });
      else kit.box(m, T, h, l + ext, e.fixed, y, md + off, 0, { ao: [aoF, e.yt], uv: 3 });
    };
    if (e.kind === 'wall') put(e.yb, e.yt);
    else if (e.kind === 'door') put(10.5, e.yt); // opening below 10.5 m: the roll-up exit door (night/m4.js) closes it
    else if (e.kind === 'header') put(e.yb, e.yt, 'wall');
    else if (e.kind === 'doorway') {
      put(0, e.yt, mat, e.from, mid - 0.8); put(0, e.yt, mat, mid + 0.8, e.to);
      put(0, UPPER, mat, mid - 0.8, mid + 0.8); put(UPPER + 2.3, e.yt, mat, mid - 0.8, mid + 0.8);
      for (const t of [mid - 0.8, mid + 0.8]) e.axis === 'x' ? kit.box('dark', 0.12, 2.3, 0.4, t, UPPER + 1.15, e.fixed) : kit.box('dark', 0.4, 2.3, 0.12, e.fixed, UPPER + 1.15, t);
    } else if (e.kind === 'window') {
      const sill = UPPER + 1.0, top = UPPER + 2.7;
      put(0, sill); put(top, e.yt); windows.push(e);
      for (let k = 0; k <= 4; k++) { const t = e.from + k * (len / 4); e.axis === 'x' ? kit.box('dark', 0.12, top - sill, 0.22, t, (sill + top) / 2, e.fixed) : kit.box('dark', 0.22, top - sill, 0.12, e.fixed, (sill + top) / 2, t); }
      e.axis === 'x' ? kit.box('dark', len, 0.1, 0.4, mid, sill + 0.05, e.fixed) : kit.box('dark', 0.4, 0.1, len, e.fixed, sill + 0.05, mid);
    } else if (e.kind === 'rail') buildRail(kit, e, fenceGeos);
  }
  if (fenceGeos.length) {
    const fence = new THREE.Mesh(mergeGeometries(fenceGeos), dirty(new THREE.MeshStandardMaterial({ map: meshTex(), alphaTest: 0.5, side: THREE.DoubleSide, color: 0x4a4e50, metalness: 0.25, roughness: 0.9 }), { rough: 0.9, metal: 0.25 }));
    fence.castShadow = true; fence.receiveShadow = true; fence.name = 'fence'; scene.add(fence);
  }
  // glass
  const glassGeos = windows.map(e => {
    const len = e.to - e.from, mid = (e.from + e.to) / 2, g = new THREE.PlaneGeometry(len, 1.7);
    if (e.axis === 'z') g.rotateY(Math.PI / 2);
    g.translate(e.axis === 'x' ? mid : e.fixed, UPPER + 1.85, e.axis === 'x' ? e.fixed : mid); return g;
  });
  if (glassGeos.length) {
    const glass = new THREE.Mesh(mergeGeometries(glassGeos), dirty(new THREE.MeshStandardMaterial({ color: 0x6a787a, roughness: 0.85, metalness: 0.0, transparent: true, opacity: 0.11, side: THREE.DoubleSide, depthWrite: false }), { ao: 0.5, rough: 0.85, metal: 0 }));
    glass.name = 'glass'; scene.add(glass);
  }
  // floors + ceilings
  for (let r = 0; r < ROWS; r++) for (let c = 0; c < COLS; c++) {
    const ch = cellAt(c, r); if (!walkable(ch)) continue;
    const x = c * CELL + CELL / 2, z = r * CELL + CELL / 2;
    if (ch !== 's') kit.plane(ch === 'M' ? 'tile' : elevated(ch) ? 'plate' : 'floor', CELL, CELL, x, baseHeight(ch), z, true, ch === 'M' ? 1.2 : elevated(ch) ? 2 : 3);
    if (ch === 'c' || ch === 's') kit.plane('floor', CELL, CELL, x, 0, z, true, 3);  // ground below catwalk / stairs
    kit.plane('ceil', CELL, CELL, x, ceilOf(ch), z, false, 4);
    if (elevated(ch)) { kit.box('dark', CELL, 0.12, CELL, x, UPPER - 0.07, z); kit.box('rust', 0.25, 0.4, CELL, x - 1.6, UPPER - 0.33, z); kit.box('rust', 0.25, 0.4, CELL, x + 1.6, UPPER - 0.33, z); }
  }
  // steel stairs: treads + stringers (physics uses the ramp in heightAt)
  for (const key in STAIRS) {
    const [c, r] = key.split(',').map(Number), [a, b] = STAIRS[key], steps = 9, x = c * CELL + CELL / 2;
    for (let i = 0; i < steps; i++) {
      const top = a + (b - a) * (i + 1) / steps, zc = (r + 1) * CELL - (i + 0.5) * (CELL / steps);
      kit.box('plate', 3.2, 0.06, CELL / steps + 0.04, x, top - 0.03, zc, 0, { uv: 1 });
      kit.box('hazard', 3.2, 0.03, 0.06, x, top - 0.005, zc + CELL / steps / 2 - 0.03, 0, { uv: 0.5 });
    }
    const ang = Math.atan2(b - a, CELL), L = CELL / Math.cos(ang);
    for (const sx of [-1.65, 1.65]) kit.box('rust', 0.1, 0.35, L, x + sx, (a + b) / 2 - 0.15, r * CELL + CELL / 2, 0, { rx: ang });
  }
  return { edges, segments: mergeSegments(edges), windows };
}

// Railing on the elevated side of an edge (catwalk/stairs over the hall) + wire-mesh cage below it.
function buildRail(kit, e, fenceGeos) {
  const elevSide = (e.cell === 'c' || e.cell === 's') ? [e.c, e.r] : [e.nc, e.nr];
  const hAt = t => { // floor height at a point along the edge, sampled just inside the elevated cell
    const ex = e.axis === 'x' ? t : e.fixed + (elevSide[0] * CELL + CELL / 2 > e.fixed ? 0.2 : -0.2);
    const ez = e.axis === 'x' ? e.fixed + (elevSide[1] * CELL + CELL / 2 > e.fixed ? 0.2 : -0.2) : t;
    return heightAt(ex, ez);
  };
  const ha = hAt(e.from + 0.01), hb = hAt(e.to - 0.01), len = e.to - e.from, mid = (e.from + e.to) / 2;
  const ang = Math.atan2(hb - ha, len);
  for (const [dy, th] of [[1.05, 0.06], [0.55, 0.04], [0.08, 0.12]]) {
    const y = (ha + hb) / 2 + dy;
    if (e.axis === 'x') kit.box(dy < 0.1 ? 'hazard' : 'metal', len, th, 0.05, mid, y, e.fixed, 0, { rz: ang, uv: 0.6 });
    else kit.box(dy < 0.1 ? 'hazard' : 'metal', 0.05, th, len, e.fixed, y, mid, 0, { rx: -ang, uv: 0.6 });
  }
  for (let t = e.from; t <= e.to + 1e-3; t += 2) {
    const h = ha + (hb - ha) * (t - e.from) / len;
    if (e.axis === 'x') kit.box('metal', 0.05, 1.1, 0.05, t, h + 0.55, e.fixed); else kit.box('metal', 0.05, 1.1, 0.05, e.fixed, h + 0.55, t);
    if (h > 0.5 && Math.abs((t - e.from) % 4) < 1e-3) { // support column down to the floor
      if (e.axis === 'x') kit.box('dark', 0.22, h, 0.22, t, h / 2, e.fixed); else kit.box('dark', 0.22, h, 0.22, e.fixed, h / 2, t);
    }
  }
  // wire-mesh cage below the deck (custom quad following the slope)
  const g = new THREE.BufferGeometry(), y0 = 0.02, a = Math.max(0.05, ha - 0.15), b = Math.max(0.05, hb - 0.15);
  const P = e.axis === 'x' ? [e.from, y0, e.fixed, e.to, y0, e.fixed, e.to, b, e.fixed, e.from, a, e.fixed] : [e.fixed, y0, e.from, e.fixed, y0, e.to, e.fixed, b, e.to, e.fixed, a, e.from];
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3));
  g.setAttribute('uv', new THREE.Float32BufferAttribute([0, 0, len / 1.2, 0, len / 1.2, b / 1.2, 0, a / 1.2], 2));
  g.setIndex([0, 1, 2, 0, 2, 3]); g.computeVertexNormals(); fenceGeos.push(g);
}
function meshTex() {
  const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d');
  g.strokeStyle = '#fff'; g.lineWidth = 3; g.beginPath(); g.moveTo(0, 0); g.lineTo(64, 64); g.moveTo(64, 0); g.lineTo(0, 64); g.stroke();
  g.strokeRect(0, 0, 64, 64);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.colorSpace = THREE.SRGBColorSpace; return t;
}

function mergeSegments(edges) {
  const groups = new Map();
  const add = (k, a, b) => { if (!groups.has(k)) groups.set(k, []); groups.get(k).push([a, b]); };
  for (const e of edges) {
    if (e.open) continue; const k = e.axis + e.fixed;
    if (e.kind === 'doorway') { const m = (e.from + e.to) / 2; add(k, e.from, m - 0.8); add(k, m + 0.8, e.to); } else add(k, e.from, e.to);
  }
  const segs = [];
  for (const [k, list] of groups) {
    const axis = k[0], fixed = parseFloat(k.slice(1)); list.sort((p, q) => p[0] - q[0]);
    let [a, b] = list[0];
    const flush = () => segs.push(axis === 'x' ? { ax: a, az: fixed, bx: b, bz: fixed } : { ax: fixed, az: a, bx: fixed, bz: b });
    for (let i = 1; i < list.length; i++) { if (list[i][0] <= b + 1e-3) b = Math.max(b, list[i][1]); else { flush(); [a, b] = list[i]; } }
    flush();
  }
  return segs;
}
