// Places the detailed bpy GLB props and dim hanging work lights.
import * as THREE from 'three';
import { loadGLB, place, instanceStatic } from './models.js';
import { grunge } from './grunge.js';

const FILES = ['press','furnace','silo','silo_sm','conveyor','crane_hoist','crane_girder','boiler','crate','crate_sm','barrel','mess_table','tray','work_lamp'];

export async function placeDetailedProps(scene, kit) {
  const pack = {};
  await Promise.all(FILES.map(async n => { pack[n] = await loadGLB('models/' + n + '.glb'); }));
  const roots = [];
  const P = (n, x, z, yaw=0, scale=1, col=null) => { const r = place(scene, kit, pack[n], x, z, yaw, scale, col); r.userData.kind = n; roots.push(r); return r; };

  // mess hall: two long tables (scaled), trays scattered
  P('mess_table', 8.5, 28, Math.PI/2, 1, [2.6, 9.2]);
  P('mess_table', 12.5, 28, Math.PI/2, 1, [2.6, 9.2]);
  for (const tx of [8.5, 12.5]) for (let z = 20.5; z < 36; z += 1.2) {
    if (((z * 7 + tx) | 0) % 5 === 0) continue;
    const t = P('tray', tx + (((z*3)|0)%2?0.32:-0.32), z, (z%2)*0.15, 1, null);
    t.position.y = 0.81;
  }

  // main hall machines
  P('press', 40, 18, 0, 1, [3.4, 2.6]);
  P('press', 62, 18, 0, 1, [3.4, 2.6]);
  P('press', 30, 42, Math.PI, 1, [3.4, 2.6]);
  P('press', 60, 42.5, Math.PI, 1, [3.4, 2.6]);
  // conveyors: 4 m segments
  for (let x = 28; x <= 40; x += 4) P('conveyor', x, 30, 0, 1, [4.0, 1.3]);
  for (let x = 49.5; x <= 61.5; x += 4) P('conveyor', x, 30, 0, 1, [4.0, 1.3]);
  P('silo', 77.5, 41.5, 0, 1, [5.4, 5.4]);
  P('silo_sm', 70.5, 43.6, 0.4, 1, [4.0, 4.0]);
  // crane girder + hoist (girder is 18 m, hall is 36 m wide in z — place two or scale)
  const girder = P('crane_girder', 51.1, 30, Math.PI / 2, 1, null);
  girder.position.y = 11.6;
  girder.scale.set(34/16, 1, 1); // local X is hall depth after yaw
  const hoist = P('crane_hoist', 51.1, 27, 0, 1, null);
  hoist.position.y = 10.7;
  // crates / barrels
  for (const [n, x, z, y] of [
    ['crate', 37, 41, 0], ['crate_sm', 37.4, 42.5, 0.15], ['crate_sm', 36, 42.2, -0.2],
    ['crate', 66, 20, 0.2], ['crate', 66.5, 21.6, -0.1], ['crate_sm', 52, 38.5, 0],
    ['crate', 74, 26, 0.1], ['crate_sm', 74.3, 27.4, 0], ['crate', 27, 24.5, 0.1],
  ]) { const o = P(n, x, z, y, 1, [1.15, 1.15]); }
  P('crate_sm', 37.2, 41.2, 0.3, 1, null).position.y = 1.12;
  for (const [x, z] of [[24, 34], [24.8, 34.6], [24.2, 35.4], [78, 21.5], [78.7, 22.3], [58, 45.5], [45.5, 46.2]])
    P('barrel', x, z, (x*0.3)%1, 1, [0.7, 0.7]);

  // boiler hall
  P('furnace', 39, 59.2, 0, 1, [3.8, 3.0]);
  P('furnace', 51, 59.2, 0, 1, [3.8, 3.0]);
  P('furnace', 63, 59.2, 0, 1, [3.8, 3.0]);
  P('boiler', 42, 71.6, 0, 1, [7.2, 3.2]);
  P('boiler', 58, 71.6, 0, 1, [7.2, 3.2]);
  P('silo_sm', 75.5, 61.5, 0.2, 0.85, [3.4, 3.4]);
  P('crate', 70, 68, 0.1, 1, [1.2, 1.2]); P('crate_sm', 70.4, 69.4, 0, 1, [0.9, 0.9]); P('crate', 35, 67, 0.2, 1, [1.1, 1.1]);

  // hanging work lights — emissive fixtures; a small pool of dim, shadowless down-lights
  // rides the nearest lamps so the upper volume and machine tops read from the mezzanine / CCTV
  // without flooding the floor.
  const lampPos = [];
  for (let x = 28; x <= 76; x += 8) for (const z of [18, 30, 42]) lampPos.push([x, 9.6, z]);
  for (let x = 39; x <= 63; x += 12) for (const z of [62, 72]) lampPos.push([x, 8.2, z]);
  const lamps = lampPos.map(([x, y, z]) => { const o = place(scene, kit, pack.work_lamp, x, z, 0, 1, null); o.position.y = y; return o; });
  const pool = [];
  for (let i = 0; i < 5; i++) {
    const l = new THREE.PointLight(0xffe2b0, 0, 14, 1.45); l.castShadow = false; scene.add(l); pool.push(l);
  }
  // worn Russian enamel signs on the machines (one atlas, one merged mesh)
  addSigns(scene, roots);
  const inst = instanceStatic(scene, roots);
  console.log('props instanced', inst);
  // failing lamps: a few dead, a few stuttering; the same state drives the volumetric lamp cones in post.js
  const lampFlicker = new Float32Array(32).fill(1);
  const lampKind = lampPos.map((_, i) => [3, 8, 13, 17].includes(i) ? 'dead' : ([1, 6, 10, 15, 19, 22].includes(i) ? 'failing' : 'ok'));
  const lampSt = lampPos.map(() => ({ burst: 0, next: Math.random() * 4 }));
  let lt = 0;
  return {
    pack, lamps, lampPos, pool, inst, lampFlicker,
    update(dt, playerPos) {
      lt += dt;
      lampPos.forEach((_, i) => {
        const st = lampSt[i], k = lampKind[i]; st.next -= dt; let v = 0.75;
        if (k === 'dead') v = 0;
        else if (k === 'failing') {
          if (st.next < 0) { st.burst = 0.25 + Math.random() * 1.2; st.next = st.burst + 1 + Math.random() * 4; }
          st.burst -= dt; v = st.burst > 0 ? (Math.random() < 0.5 ? 0.05 : 0.5 + Math.random() * 0.5) : 0.7;
        } else v = 0.7 + 0.05 * Math.sin(lt * 90 + i);
        if (i < 32) lampFlicker[i] = v;
      });
      // assign 5 dim lights to nearest hanging lamps (readable from the mezzanine, still dark on the floor)
      const ranked = lampPos.map((p, i) => [Math.hypot(p[0]-playerPos.x, p[2]-playerPos.z), i]).sort((a,b)=>a[0]-b[0]);
      pool.forEach((l, k) => {
        const p = lampPos[ranked[k][1]];
        l.position.set(p[0], p[1]-0.3, p[2]);
        l.intensity = 4.6 * (ranked[k][1] < 32 ? lampFlicker[ranked[k][1]] : 0.7); // dim; flickers with its lamp
      });
    }
  };
}

// ---- Russian signage: canvas atlas, eroded enamel, merged into one mesh ----
const SIGNS = [
  // text lines, bg, fg, w, h (metres)
  { t: ['ОПАСНО!', 'НЕ ВКЛЮЧАТЬ', 'ПРИ РЕМОНТЕ'], bg: '#b8962a', fg: '#111', w: 0.6, h: 0.3 },
  { t: ['ПРЕСС  П-6330', 'ЗАВОД №3 · 1974'], bg: '#6e7476', fg: '#151515', w: 0.88, h: 0.2 },
  { t: ['380 В'], bg: '#a8291c', fg: '#f0e6d0', w: 0.5, h: 0.2, bolt: true },
  { t: ['КОТЁЛ №2', 'Р раб. 12 кгс/см²'], bg: '#c9c1a8', fg: '#141414', w: 0.68, h: 0.34 },
  { t: ['ГОРЯЧО!', 'НЕ ПОДХОДИТЬ'], bg: '#a8291c', fg: '#f0e6d0', w: 0.7, h: 0.32 },
  { t: ['ВЫСОКОЕ ДАВЛЕНИЕ'], bg: '#b8962a', fg: '#111', w: 0.9, h: 0.2 },
];
function signAtlas() {
  const W = 1024, H = 512, c = document.createElement('canvas'); c.width = W; c.height = H; const g = c.getContext('2d');
  const cells = []; const cw = W / 2, ch = H / 3;
  SIGNS.forEach((s, i) => {
    const x0 = (i % 2) * cw, y0 = Math.floor(i / 2) * ch; const pad = 8;
    g.fillStyle = s.bg; g.fillRect(x0 + pad, y0 + pad, cw - 2 * pad, ch - 2 * pad);
    g.strokeStyle = s.fg; g.lineWidth = 6; g.strokeRect(x0 + pad + 10, y0 + pad + 10, cw - 2 * pad - 20, ch - 2 * pad - 20);
    g.fillStyle = s.fg; g.textAlign = 'center'; g.textBaseline = 'middle';
    const n = s.t.length, fs = n === 1 ? 64 : n === 2 ? 50 : 38;
    g.font = `700 ${fs}px "Noto Sans", "DejaVu Sans", Arial, sans-serif`;
    s.t.forEach((line, k) => g.fillText(line, x0 + cw / 2, y0 + ch / 2 + (k - (n - 1) / 2) * fs * 1.12, cw - 60));
    // erosion: chips (show dark metal), rust bleed, scratches, grime
    for (let k = 0; k < 260; k++) {
      const x = x0 + pad + Math.random() * (cw - 2 * pad), y = y0 + pad + Math.random() * (ch - 2 * pad), r = Math.random() ** 3 * 14 + 1;
      g.fillStyle = Math.random() < 0.6 ? 'rgba(28,26,24,0.95)' : 'rgba(96,44,20,0.8)';
      g.beginPath(); g.ellipse(x, y, r, r * (0.4 + Math.random()), Math.random() * 3, 0, 7); g.fill();
    }
    for (let k = 0; k < 40; k++) {
      g.strokeStyle = `rgba(20,18,16,${0.2 + Math.random() * 0.4})`; g.lineWidth = Math.random() * 2 + 0.5;
      const x = x0 + Math.random() * cw, y = y0 + Math.random() * ch; g.beginPath(); g.moveTo(x, y); g.lineTo(x + (Math.random() - 0.5) * 120, y + (Math.random() - 0.5) * 30); g.stroke();
    }
    const gr = g.createLinearGradient(0, y0, 0, y0 + ch); gr.addColorStop(0, 'rgba(0,0,0,0.05)'); gr.addColorStop(1, 'rgba(30,22,14,0.55)');
    g.fillStyle = gr; g.fillRect(x0 + pad, y0 + pad, cw - 2 * pad, ch - 2 * pad);
    // rust drip from the bottom bolts
    for (const bx of [x0 + 30, x0 + cw - 30]) { const dr = g.createLinearGradient(0, y0 + ch - 40, 0, y0 + ch); dr.addColorStop(0, 'rgba(110,50,20,0.7)'); dr.addColorStop(1, 'rgba(110,50,20,0)'); g.fillStyle = dr; g.fillRect(bx - 4, y0 + ch - 40, 8, 40); }
    cells.push([x0 / W, 1 - (y0 + ch) / H, cw / W, ch / H]);
  });
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return { t, cells };
}
function addSigns(scene, roots) {
  const { t, cells } = signAtlas();
  const geos = [];
  const put = (root, idx, lx, ly, lz, ry = 0) => {
    const s = SIGNS[idx], [u, v, w, h] = cells[idx];
    const g = new THREE.PlaneGeometry(s.w, s.h); const uv = g.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, u + uv.getX(i) * w, v + uv.getY(i) * h);
    const m = new THREE.Matrix4().makeRotationY(ry).setPosition(lx, ly, lz);
    root.updateMatrixWorld(true); g.applyMatrix4(new THREE.Matrix4().multiplyMatrices(root.matrixWorld, m)); geos.push(g);
  };
  for (const r of roots) {
    const n = r.userData.kind;
    if (n === 'press') { put(r, 0, -1.35, 2.35, 0.312); put(r, 1, 0, 0.55, 1.302); put(r, 2, 0, 3.85, 1.252); put(r, 5, 0, 4.05, 1.112); }
    else if (n === 'boiler') { put(r, 3, -1.0, 1.6, 1.382); }
    else if (n === 'furnace') { put(r, 4, 0, 2.45, 1.402); }
  }
  if (!geos.length) return;
  const geo = mergeGeos(geos);
  const mat = grunge(new THREE.MeshStandardMaterial({ map: t, roughness: 0.85, metalness: 0.1, polygonOffset: true, polygonOffsetFactor: -2 }), 'machine', { edge: 0, rust: 0.25, streak: 0.4 });
  const mesh = new THREE.Mesh(geo, mat); mesh.receiveShadow = true; mesh.name = 'signs'; scene.add(mesh);
}
function mergeGeos(list) {
  let n = 0; list.forEach(g => n += g.index.count);
  const pos = [], nor = [], uv = [], idx = []; let base = 0;
  for (const g of list) {
    pos.push(...g.attributes.position.array); nor.push(...g.attributes.normal.array); uv.push(...g.attributes.uv.array);
    for (const i of g.index.array) idx.push(i + base); base += g.attributes.position.count;
  }
  const out = new THREE.BufferGeometry();
  out.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); out.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  out.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); out.setIndex(idx); return out;
}
