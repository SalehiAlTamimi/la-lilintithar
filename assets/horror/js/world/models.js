// GLB loader + shared PBR: every factory model and the robot share ONE material per role (so identical props
// batch into InstancedMeshes), using CC0 ambientCG sets with proper normal + roughness/metal maps on box UVs,
// plus the grunge layer (rust, edge wear, oil, dust) from grunge.js.
import * as THREE from 'three';
import { GLTFLoader } from '../vendor/GLTFLoader.js';
import { clone as cloneSkinned } from '../vendor/SkeletonUtils.js';
import { wear, ensureUV2 } from './wear.js';
import { grunge } from './grunge.js';

const loader = new GLTFLoader();
const cache = new Map();
export async function loadGLB(url) {
  if (cache.has(url)) return cache.get(url);
  const p = loader.loadAsync(url); cache.set(url, p); return p;
}

const TL = new THREE.TextureLoader();
const texCache = new Map();
function tex(name, srgb, flipY = true) {
  const key = name + (flipY ? '' : '|nf');
  if (texCache.has(key)) return texCache.get(key);
  const t = TL.load('tex/' + name); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 4; t.flipY = flipY;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace; texCache.set(key, t); return t;
}
// ambientCG set: <k>_c (colour), <k>_n (GL normal), <k>_orm (G = roughness, B = metalness)
function setMat(k, o = {}) {
  const orm = tex(k + '_orm.jpg', false);
  return new THREE.MeshStandardMaterial({
    map: tex(k + '_c.jpg', true), normalMap: tex(k + '_n.jpg', false), roughnessMap: orm, metalnessMap: o.metalMap === false ? null : orm,
    normalScale: new THREE.Vector2(o.ns ?? 1, o.ns ?? 1), color: o.color ?? 0xffffff, roughness: o.rough ?? 1, metalness: o.metal ?? 1,
  });
}
function kitMat(kitMats, src, o = {}) {
  const m = (kitMats[src] || kitMats.metal).clone(); m.vertexColors = false;
  if (o.color !== undefined) m.color.setHex(o.color);
  if (o.rough !== undefined) m.roughness = o.rough; if (o.metal !== undefined) m.metalness = o.metal;
  return m;
}

// Cold dark greys, rust browns, dull Soviet green; red only as accents.
const ROLES = {
  paint:  km => grunge(setMat('paint', { color: 0x8a9690, rough: 1, metal: 1 }), 'machine', { dirt: true }),
  paintY: km => grunge(setMat('paint', { color: 0xc0a050, rough: 1, metal: 1 }), 'machine', { dirt: true }),
  paintR: km => grunge(setMat('paint', { color: 0xb04a3a, rough: 1, metal: 1 }), 'machine', { dirt: true }),
  metal:  km => grunge(setMat('steel', { color: 0x4c5156, rough: 1, metal: 0.7 }), 'machine', { dirt: true, minRough: 0.62 }),
  plate:  km => grunge(kitMat(km, 'plate', { color: 0x62686c, rough: 1, metal: 0.45 }), 'machine', { dirt: true, minRough: 0.7 }),
  dark:   km => grunge(setMat('gun', { color: 0x4a4e54, rough: 1, metal: 1, ns: 0.8 }), 'machine', { dirt: true }),
  rust:   km => grunge(kitMat(km, 'rust', { color: 0x9a7868, rough: 1, metal: 0.2 }), 'machine', { dirt: true, rust: 0.8 }),
  corr:   km => grunge(kitMat(km, 'corr', { color: 0x8a8e92 }), 'machine', { dirt: true }),
  wood:   km => grunge(setMat('planks', { color: 0x7a6e64, rough: 1, metal: 0, metalMap: false }), 'wood', { dirt: true }),
  hazard: km => { const h = km.hazard.clone(); h.vertexColors = false; return grunge(h, 'machine', { dirt: true, edge: 0.9 }); },
  rubber: km => grunge(new THREE.MeshStandardMaterial({ color: 0x111112, roughness: 0.9, metalness: 0 }), 'machine', { dirt: true, rust: 0 }),
  cable:  km => grunge(new THREE.MeshStandardMaterial({ color: 0x141414, roughness: 0.72, metalness: 0.1, normalMap: tex('fabric_n.jpg', false), normalScale: new THREE.Vector2(0.6, 0.6) }), 'machine', { dirt: true, rust: 0.1, edge: 0.2 }),
  tray:   km => grunge(setMat('steel', { color: 0x6a6e72, rough: 1, metal: 0.6 }), 'tray', { dirt: true, minRough: 0.7 }),
  food:   km => grunge(new THREE.MeshStandardMaterial({ color: 0x4a4434, roughness: 1, metalness: 0 }), 'tray', { dirt: true, edge: 0 }),
  glass:  km => { const m = new THREE.MeshStandardMaterial({ color: 0x5a6668, roughness: 0.7, metalness: 0.05, transparent: true, opacity: 0.2 }); return m; },
  sleeve: km => new THREE.MeshStandardMaterial({ color: 0x1a1c20, roughness: 1, metalness: 0 }),
  // robot: scorched, scratched gunmetal + rusted plates; black rubber/braided cable muscle; bright worn steel rods
  armor:  km => grunge(setMat('gun', { color: 0x585c64, rough: 1, metal: 1, ns: 1.3 }), 'robot', { dirt: true }),
  armorR: km => grunge(setMat('gun', { color: 0x6a5850, rough: 1, metal: 1, ns: 1.2 }), 'robot', { dirt: true, rust: 0.9 }),
  rsteel: km => grunge(setMat('steel', { color: 0x5a5f65, rough: 0.85, metal: 0.9 }), 'robot', { dirt: true, soot: 0.45, rust: 0.25, minRough: 0.52 }),
  rcable: km => grunge(new THREE.MeshStandardMaterial({ color: 0x232428, roughness: 0.55, metalness: 0.3, normalMap: tex('fabric_n.jpg', false), normalScale: new THREE.Vector2(1, 1) }), 'robot', { dirt: true, rust: 0.05, edge: 0.15 }),
  copper: km => grunge(new THREE.MeshStandardMaterial({ color: 0xa0603a, roughness: 0.45, metalness: 1 }), 'robot', { dirt: true, rust: 0.1 }),
  // robot v4 (gaunt skeletal machine): black oily metal, pale scuffed enamel faceplate, frayed cable tendons.
  // All share the baked atlas: robot_n (tangent normal, corrosion pitting) + robot_ao (glTF UVs -> flipY false).
  oil:    km => grunge(rimLight(robotMat({ color: 0x0d0e10, roughness: 0.32, metalness: 0.85 })), 'robot', { dirt: true, rust: 0.35, edge: 0.25, grime: 0.7, streak: 0.9, dust: 0.05, soot: 0.2, minRough: 0.28, scale: 2.2 }),
  enamel: km => grunge(robotMat({ color: 0x4a463f, roughness: 0.8, metalness: 0.0 }), 'tray', { dirt: true, grime: 1.0, edge: 0.0, oil: 0.5, dust: 0.15, rust: 0.15, scale: 7.0, minRough: 0.5 }),
  tendon: km => grunge(rimLight(robotMat({ color: 0x141210, roughness: 0.7, metalness: 0.1, extraN: 'fabric_n.jpg' })), 'robot', { dirt: true, rust: 0.1, edge: 0.0, soot: 0.0, minRough: 0.55 }),
  rmetal: km => grunge(robotMat({ color: 0x3a3c40, roughness: 0.45, metalness: 1.0 }), 'robot', { dirt: true, rust: 0.4, soot: 0.3, minRough: 0.4 }),
  rdark:  km => grunge(new THREE.MeshStandardMaterial({ color: 0x070708, roughness: 0.55, metalness: 0.6 }), 'robot', { dirt: true }),
};
function robotMat(o) {
  const m = new THREE.MeshStandardMaterial({ color: o.color, roughness: o.roughness, metalness: o.metalness,
    normalMap: tex('robot_n.jpg', false, false), normalScale: new THREE.Vector2(1.4, 1.4), aoMap: tex('robot_ao.jpg', false, false), aoMapIntensity: 1.0,
    map: tex('robot_ao.jpg', false, false) });   // AO also as a diffuse multiply: grime stays dark in cracks under direct light
  return m;
}
// faint cold fresnel edge so the thin black limbs separate from the black background as a silhouette
function rimLight(m, color = 0x2a3850, power = 3.0) {
  const prev = m.onBeforeCompile; const rc = new THREE.Color(color);
  m.onBeforeCompile = (sh, r) => {
    if (prev) prev(sh, r);
    sh.uniforms.uRimC = { value: rc };
    sh.fragmentShader = sh.fragmentShader.replace('#include <common>', '#include <common>\nuniform vec3 uRimC;')
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
        { float fr = pow(1.0 - clamp(abs(dot(normal, normalize(vViewPosition))), 0.0, 1.0), ${power.toFixed(1)});
          totalEmissiveRadiance += uRimC * fr; }`);
  };
  const k0 = m.customProgramCacheKey ? m.customProgramCacheKey.bind(m) : () => '';
  m.customProgramCacheKey = () => k0() + '|rim' + power;
  return m;
}
const EMISSIVE = {
  ember: () => new THREE.MeshStandardMaterial({ color: 0x200400, emissive: 0xff3a08, emissiveIntensity: 2.2, roughness: 0.9 }),
  eyeRed: () => new THREE.MeshStandardMaterial({ color: 0x100000, emissive: 0xff1006, emissiveIntensity: 3.2, roughness: 0.2, fog: false, toneMapped: false }),
  eyeDead: () => new THREE.MeshStandardMaterial({ color: 0x050607, roughness: 0.08, metalness: 0.4 }), // dead black lens, glossy
  lens: () => new THREE.MeshBasicMaterial({ color: 0xfff6e8, toneMapped: false }),
  lampGlow: () => new THREE.MeshStandardMaterial({ color: 0x302010, emissive: 0xffd48a, emissiveIntensity: 2.4, fog: false }),
};
// legacy robot names -> new roles
const ALIAS = { cable_r: 'rcable' };

const matCache = new Map();
export function roleMaterial(role, kitMats) {
  role = ALIAS[role] || role;
  if (matCache.has(role)) return matCache.get(role);
  let m;
  if (EMISSIVE[role]) m = EMISSIVE[role]();
  else if (ROLES[role]) m = ROLES[role](kitMats);
  else m = ROLES.metal(kitMats);
  m.name = role; matCache.set(role, m); return m;
}

export function applySharedPBR(root, kitMats, { robot = false } = {}) {
  const map = robot ? { cable: 'rcable', metal: 'rmetal', dark: 'rdark' } : {};
  root.traverse(o => {
    if (!o.isMesh) return;
    o.castShadow = o.receiveShadow = true;
    const pick = mat => { const role = (mat.name || 'metal').split('.')[0]; return roleMaterial(map[role] || role, kitMats); };
    o.material = Array.isArray(o.material) ? o.material.map(pick) : pick(o.material);
    if (o.geometry) ensureUV2(o.geometry);
  });
}

export function instanceOf(gltf, kitMats) {
  const root = cloneSkinned(gltf.scene);
  applySharedPBR(root, kitMats);
  return root;
}

export function place(scene, kit, gltf, x, z, yaw = 0, scale = 1, collide = null) {
  const root = instanceOf(gltf, kit.mats);
  root.position.set(x, 0, z); root.rotation.y = yaw;
  if (scale !== 1) root.scale.setScalar(scale);
  root.updateMatrixWorld(true);
  scene.add(root);
  if (collide) {
    const [w, d] = collide;
    kit.collide(x, z, w * (typeof scale === 'number' ? scale : 1), d * (typeof scale === 'number' ? scale : 1));
  }
  return root;
}

// Collapse repeated static meshes (same geometry + material) into InstancedMeshes: one draw call per batch.
export function instanceStatic(scene, roots) {
  const groups = new Map();
  for (const r of roots) {
    r.updateMatrixWorld(true);
    r.traverse(o => { if (o.isMesh && !o.isSkinnedMesh && !o.isInstancedMesh) { const k = o.geometry.uuid + '|' + o.material.uuid; if (!groups.has(k)) groups.set(k, []); groups.get(k).push(o); } });
  }
  let batches = 0, removed = 0;
  for (const list of groups.values()) {
    if (list.length < 2) continue;
    const im = new THREE.InstancedMesh(list[0].geometry, list[0].material, list.length);
    list.forEach((o, i) => { im.setMatrixAt(i, o.matrixWorld); o.parent && o.parent.remove(o); });
    im.castShadow = im.receiveShadow = true; im.computeBoundingSphere(); im.name = 'inst_' + list[0].name;
    scene.add(im); batches++; removed += list.length;
  }
  return { batches, removed };
}
