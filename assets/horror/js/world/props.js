// Props built from kit primitives (original, procedural — no third-party models). Everything static is merged.
import * as THREE from 'three';
import { UPPER } from './factoryLayout.js';

function signTexture(text, bg = '#1d2a22', fg = '#d8d2b8', w = 512, h = 128) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d');
  g.fillStyle = bg; g.fillRect(0, 0, w, h); g.strokeStyle = fg; g.lineWidth = 6; g.strokeRect(8, 8, w - 16, h - 16);
  g.fillStyle = fg; g.font = `700 ${h * 0.5}px "Noto Sans", sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, w / 2, h / 2 + 4);
  for (let i = 0; i < 400; i++) { g.fillStyle = `rgba(0,0,0,${Math.random() * 0.25})`; g.fillRect(Math.random() * w, Math.random() * h, 3, 3); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t;
}
export function sign(scene, text, x, y, z, ry, w = 1.6, opt = {}) {
  const tex = signTexture(text, opt.bg, opt.fg);
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, w / 4), new THREE.MeshStandardMaterial({ map: tex, roughness: 0.8, emissive: opt.glow ? 0xffffff : 0x000000, emissiveMap: opt.glow ? tex : null, emissiveIntensity: opt.glow ?? 0 }));
  m.position.set(x, y, z); m.rotation.y = ry; m.receiveShadow = true; scene.add(m); return m;
}
// pipe run helper: straight run with flanges/brackets every ~3 m
function run(kit, x1, z1, x2, z2, y, rad, m = 'rust') {
  const len = Math.hypot(x2 - x1, z2 - z1), axis = Math.abs(x2 - x1) > Math.abs(z2 - z1) ? 'x' : 'z';
  kit.cyl(m, rad, len, (x1 + x2) / 2, y, (z1 + z2) / 2, axis, { seg: rad > 0.2 ? 16 : 10 });
  for (let t = 1.5; t < len; t += 3) { const x = x1 + (x2 - x1) * t / len, z = z1 + (z2 - z1) * t / len; kit.cyl('dark', rad * 1.3, 0.09, x, y, z, axis, { seg: 12 }); }
}
function chain(kit, x, z, yTop, yBot) {
  for (let y = yTop; y > yBot; y -= 0.16) kit.box('dark', 0.04, 0.13, 0.025, x, y, z, ((y * 6.25) | 0) % 2 ? Math.PI / 2 : 0);
  kit._add('dark', new THREE.TorusGeometry(0.16, 0.04, 6, 12, Math.PI * 1.4), x, yBot - 0.18, z, 0, 0, Math.PI * 0.8, 1, null);
  kit.box('dark', 0.12, 0.25, 0.12, x, yBot + 0.05, z);
}

export function buildProps(kit, scene) {
  const F = UPPER;
  // ================= Canteen (x 4..16, z 16..40) =================
  // mess tables / trays are now GLB props (placeDetailedProps)
  kit.box('metal', 1.0, 1.0, 12, 4.95, 0.5, 28, 0, { collide: true }); kit.box('tray', 1.05, 0.04, 12.05, 4.95, 1.02, 28);
  for (const z of [24, 27, 30.5]) { kit.cyl('tray', 0.32, 0.45, 4.95, 1.27, z, 'y', { seg: 16 }); kit.cyl('dark', 0.34, 0.03, 4.95, 1.5, z, 'y', { seg: 16 }); }
  for (const tx of [8.5, 12.5]) for (const z of [21, 28, 35]) { kit.cyl('dark', 0.015, 1.8, tx, 5.1, z); kit.cyl('paint', 0.05, 0.25, tx, 4.1, z, 'y', { r2: 0.35, open: true, seg: 14 }); }
  run(kit, 4.4, 16.4, 4.4, 39.6, 5.2, 0.08, 'metal'); run(kit, 15.6, 16.4, 15.6, 27.5, 5.0, 0.12, 'rust');
  run(kit, 4.4, 16.4, 4.4, 26.6, 1.15, 0.14, 'rust'); run(kit, 4.4, 29.4, 4.4, 39.6, 1.15, 0.14, 'rust');
  sign(scene, 'СТОЛОВАЯ', 10, 3.6, 16.17, 0, 2.4);

  // ================= Main production hall "Цех №3" (x 20..84, z 12..48, roof 16 m) =================
  for (const x of [32, 44, 56, 68]) for (const z of [24, 36]) {          // steel I-columns up to the trusses
    kit.box('dark', 0.55, 13.2, 0.12, x, 6.6, z - 0.21); kit.box('dark', 0.55, 13.2, 0.12, x, 6.6, z + 0.21); kit.box('dark', 0.1, 13.2, 0.42, x, 6.6, z);
    kit.collide(x, z, 0.6, 0.6); kit.box('hazard', 0.62, 1.1, 0.62, x, 0.55, z, 0, { uv: 0.5 });
  }
  for (let x = 24; x <= 80; x += 8) {                                     // roof trusses
    kit.box('rust', 0.3, 0.4, 36, x, 13.2, 30);
    const ang = Math.atan2(2.4, 18), L = Math.hypot(18, 2.4);
    kit.box('rust', 0.25, 0.35, L, x, 14.4, 21, 0, { rx: ang }); kit.box('rust', 0.25, 0.35, L, x, 14.4, 39, 0, { rx: -ang });
    for (let z = 16.5; z < 44; z += 4.5) { const h = 2.4 * (1 - Math.abs(z - 30) / 18); kit.box('rust', 0.15, h, 0.15, x, 13.2 + h / 2, z); }
  }
  for (const z of [20, 40]) run(kit, 20.5, z, 83.5, z, 12.4, 0.35, 'rust');          // big ceiling mains
  for (const z of [20, 40]) for (let x = 24; x <= 80; x += 8) kit.box('dark', 0.06, 0.8, 0.06, x + 0.3, 12.9, z);
  // gantry crane: runway rails on both long walls + yellow bridge girder with hoist, chain and hook
  for (const z of [12.9, 47.1]) { kit.box('dark', 63.5, 0.6, 0.5, 52, 11, z); for (let x = 24; x <= 80; x += 8) kit.box('dark', 0.4, 0.5, 0.7, x, 10.5, z); }
  kit.box('yellow', 1.1, 1.3, 34.4, 50, 11.65, 30); kit.box('yellow', 1.1, 1.3, 34.4, 52.2, 11.65, 30);
  kit.box('dark', 3.4, 1.0, 1.4, 51.1, 11.0, 13.6); kit.box('dark', 3.4, 1.0, 1.4, 51.1, 11.0, 46.4);
  kit.box('dark', 2.6, 1.2, 2.0, 51.1, 10.5, 27); chain(kit, 50.6, 27, 9.9, 4.6); chain(kit, 51.6, 27, 9.9, 4.9);
  // machines, silos, conveyors, crates, barrels: see placeDetailedProps (GLB)
  for (const [x, z] of [[36, 22], [64, 38], [28, 32]]) chain(kit, x, z, 13, 6.5 + (x % 3));
  // pipes along the hall walls (the breakable run on the south wall is completed by pipes.js joints)
  for (const [a, b] of [[20.5, 32.6], [35.4, 62.6], [65.4, 83.6]]) { run(kit, a, 47.6, b, 47.6, 1.15, 0.16, 'rust'); run(kit, a, 47.62, b, 47.62, 3.4, 0.1, 'metal'); }
  run(kit, 20.5, 47.5, 83.5, 47.5, 9, 0.3, 'rust'); run(kit, 20.5, 12.35, 83.5, 12.35, 9.6, 0.2, 'metal');
  run(kit, 20.5, 8.45, 35.6, 8.45, 7.6, 0.24, 'rust'); run(kit, 52.4, 8.45, 83.5, 8.45, 7.6, 0.24, 'rust');
  run(kit, 20.4, 20.5, 20.4, 47.5, 6, 0.2, 'metal'); run(kit, 20.4, 20.5, 20.4, 28.6, 1.15, 0.16, 'rust'); run(kit, 20.4, 31.4, 20.4, 47.5, 1.15, 0.16, 'rust');
  run(kit, 83.6, 12.5, 83.6, 23, 6, 0.2, 'metal'); run(kit, 83.6, 33, 83.6, 47.5, 6, 0.2, 'metal');
  run(kit, 83.6, 12.5, 83.6, 36.6, 1.15, 0.16, 'rust'); run(kit, 83.6, 39.4, 83.6, 47.5, 1.15, 0.16, 'rust');
  for (const [x, z] of [[20.4, 38], [83.6, 44]]) kit.cyl('rust', 0.16, 6, x, 3, z, 'y');
  // exit door (huge, closed until 5 AM) + hazard frame + glowing ВЫХОД
  // (the door panel itself is a separate animated mesh: night/m4.js)
  kit.box('hazard', 0.3, 0.5, 7.8, 83.65, 10.25, 28, 0, { uv: 0.6 });
  for (const z of [24.2, 31.8]) kit.box('hazard', 0.3, 10, 0.4, 83.65, 5, z, 0, { uv: 0.6 });
  const exitSign = sign(scene, 'ВЫХОД', 83.48, 11.2, 28, -Math.PI / 2, 2.2, { bg: '#0b3d1f', fg: '#7dffb0', glow: 0.9 });
  sign(scene, 'ЦЕХ №3', 20.17, 9, 33, Math.PI / 2, 4);
  sign(scene, 'ОХРАНА ↑', 20.17, 3, 21.5, Math.PI / 2, 1.6);
  sign(scene, 'ОСТОРОЖНО: ПАР', 34, 2.4, 47.82, Math.PI, 1.6, { bg: '#c9a21a', fg: '#111' });
  sign(scene, 'ТЕХНИКА БЕЗОПАСНОСТИ', 60, 3.2, 12.17 - 0.0, 0, 3.2, { bg: '#5a1410', fg: '#e8d8c0' });

  // ================= Boiler / furnace hall "Котельная" (x 32..80, z 56..76, roof 12 m) =================
  // furnaces, boilers, tank, crates: see placeDetailedProps (GLB)
  run(kit, 32.5, 56.4, 79.5, 56.4, 8, 0.3, 'rust'); run(kit, 32.5, 56.5, 79.5, 56.5, 9.5, 0.18, 'metal');
  run(kit, 32.5, 75.6, 79.5, 75.6, 5, 0.2, 'metal'); run(kit, 32.5, 75.5, 79.5, 75.5, 8, 0.3, 'rust');
  run(kit, 32.5, 75.6, 54.6, 75.6, 1.15, 0.16, 'rust'); run(kit, 57.4, 75.6, 79.5, 75.6, 1.15, 0.16, 'rust');
  run(kit, 32.4, 56.5, 32.4, 75.5, 6.5, 0.22, 'rust'); run(kit, 79.6, 56.5, 79.6, 75.5, 6.5, 0.22, 'rust');
  for (const x of [39, 51, 63]) run(kit, x + 0.6, 62, x + 0.6, 75.4, 10.5, 0.15, 'metal');
  sign(scene, 'КОТЕЛЬНАЯ', 56, 7, 56.17, 0, 3);

  // ================= Locker room (x 20..28, z 60..68) =================
  for (let i = 0; i < 7; i++) { const x = 20.6 + i * 0.62; kit.box('paint', 0.6, 1.9, 0.5, x, 0.95, 60.45, 0, { uv: 1 }); kit.box('dark', 0.04, 0.2, 0.02, x + 0.2, 1.1, 60.71); }
  kit.collide(22.47, 60.45, 4.4, 0.5); kit.box('wood', 2.2, 0.06, 0.4, 24, 0.45, 64.5, 0, { collide: true });
  // service corridors: pipe runs
  run(kit, 8.4, 40.5, 8.4, 67.5, 3.6, 0.12, 'rust'); run(kit, 11.6, 40.5, 11.6, 63.5, 3.9, 0.07, 'metal');
  run(kit, 8.5, 64.4, 19.5, 64.4, 3.7, 0.1, 'metal');
  for (const x of [48.4, 72.4]) { run(kit, x, 48.4, x, 55.6, 3.6, 0.12, 'rust'); run(kit, x + 3.2, 48.4, x + 3.2, 55.6, 3.9, 0.07, 'metal'); }

  // ================= Security room (x 36..52, z 4..12, floor UPPER) =================
  kit.box('wood', 8.4, 0.07, 1.1, 44, F + 0.76, 11.2, 0, { collide: true });
  for (const x of [40, 44, 48]) for (const z of [10.8, 11.6]) kit.box('metal', 0.06, 0.74, 0.06, x, F + 0.37, z);
  kit.box('wood', 2.4, 0.07, 1.2, 38.6, F + 0.76, 6.5, 0, { collide: true });           // pistol table (pistol in M4)
  for (const [dx, dz] of [[-1.1, -0.5], [1.1, -0.5], [-1.1, 0.5], [1.1, 0.5]]) kit.box('metal', 0.06, 0.74, 0.06, 38.6 + dx, F + 0.37, 6.5 + dz);
  kit.box('plastic', 0.5, 0.06, 0.5, 44, F + 0.48, 10.0); kit.box('plastic', 0.5, 0.55, 0.06, 44, F + 0.8, 9.72); kit.cyl('metal', 0.03, 0.45, 44, F + 0.23, 10.0);
  for (const x of [47.5, 49.9]) { kit.box('paint', 1.0, 1.4, 0.6, x, F + 0.7, 4.5, 0, { collide: true, uv: 1 }); for (const y of [0.35, 0.8, 1.2]) kit.box('dark', 0.9, 0.02, 0.02, x, F + y, 4.81); }
  kit.box('metal', 2.0, 0.04, 0.4, 42, F + 1.6, 4.3); kit.box('metal', 2.0, 0.04, 0.4, 42, F + 2.1, 4.3);
  for (let i = 0; i < 7; i++) kit.box('wood', 0.22, 0.3, 0.3, 41.2 + i * 0.27, F + 1.77, 4.3);
  kit.box('dark', 1.4, 0.08, 0.3, 44, F + 3.3, 8);
  sign(scene, 'ПУЛЬТ ОХРАНЫ', 44, F + 2.85, 4.17, 0, 2.2);
  // utility closet «ПОДСОБКА» in the east end (Shamil's hero moment, M3): walls with a door gap at z 7.3..8.2 (door is dynamic, storyProps.js)
  kit.box('paint', 0.08, 2.5, 1.3, 50.6, F + 1.25, 6.65, 0, { collide: true, uv: 1 }); kit.box('paint', 0.08, 2.5, 1.2, 50.6, F + 1.25, 8.8, 0, { collide: true, uv: 1 });
  kit.box('paint', 0.08, 0.4, 0.9, 50.6, F + 2.3, 7.75, 0, { uv: 1 }); kit.box('paint', 1.4, 0.06, 3.4, 51.3, F + 2.53, 7.7, 0, { uv: 1 });
  kit.box('paint', 1.4, 2.5, 0.08, 51.3, F + 1.25, 6.0, 0, { uv: 1 }); kit.box('paint', 1.4, 2.5, 0.08, 51.3, F + 1.25, 9.4, 0, { uv: 1 });
  kit.box('dark', 0.05, 2.1, 0.06, 50.62, F + 1.05, 7.27); kit.box('dark', 0.05, 2.1, 0.06, 50.62, F + 1.05, 8.23); kit.box('dark', 0.05, 0.06, 1.02, 50.62, F + 2.1, 7.75);
  kit.box('metal', 0.5, 0.04, 1.0, 51.7, F + 1.5, 8.6); kit.box('metal', 0.5, 0.04, 1.0, 51.7, F + 0.9, 8.6);
  for (let i = 0; i < 4; i++) kit.box('wood', 0.3, 0.25, 0.22, 51.7, F + 1.65, 8.25 + i * 0.24);
  sign(scene, 'ПОДСОБКА', 50.55, F + 2.32, 8.75, -Math.PI / 2, 0.9);
  // wall gun rack (north wall) — the shotgun lies here until Shamil grabs it
  kit.box('wood', 0.9, 0.05, 0.12, 46.0, F + 1.55, 4.1); kit.box('wood', 0.06, 0.12, 0.14, 45.62, F + 1.6, 4.12); kit.box('wood', 0.06, 0.12, 0.14, 46.38, F + 1.6, 4.12);
  return { exitSign };
}

// Dim skylights in the roof — just enough to hint at the scale through the fog.
export function buildSkylights(scene) {
  const geos = [];
  for (let x = 24; x < 80; x += 8) for (const z of [22, 38]) { const g = new THREE.PlaneGeometry(6.6, 3); g.rotateX(Math.PI / 2); g.translate(x + 4, 15.95, z); geos.push(g); }
  for (let x = 36; x < 76; x += 8) { const g = new THREE.PlaneGeometry(6.6, 2.4); g.rotateX(Math.PI / 2); g.translate(x + 4, 11.95, 66); geos.push(g); }
  const m = new THREE.Mesh(mergeAll(geos), new THREE.MeshBasicMaterial({ color: 0x0f1926, fog: false }));
  m.name = 'skylights'; scene.add(m); return m;
}
function mergeAll(geos) { const pos = []; for (const g of geos) { const p = g.toNonIndexed().attributes.position.array; pos.push(...p); } const out = new THREE.BufferGeometry(); out.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); return out; }
