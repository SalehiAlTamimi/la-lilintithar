// Story props for the M3 cutscenes (all original geometry): Shamil's double-barrel shotgun, the utility-closet door,
// the bare hero bulb above it, a hand torch, muzzle flashes and spark bursts for the CCTV fight.
import * as THREE from 'three';
import { UPPER } from '../world/factoryLayout.js';

function woodTex() {
  const c = document.createElement('canvas'); c.width = 64; c.height = 256; const g = c.getContext('2d');
  g.fillStyle = '#5a3418'; g.fillRect(0, 0, 64, 256);
  for (let i = 0; i < 70; i++) { g.strokeStyle = `rgba(${30 + Math.random() * 30},${14 + Math.random() * 12},6,${0.25 + Math.random() * 0.4})`; g.lineWidth = 0.5 + Math.random() * 1.5; g.beginPath(); const x = Math.random() * 64; g.moveTo(x, 0); for (let y = 0; y <= 256; y += 16) g.lineTo(x + Math.sin(y * 0.03 + i) * 3, y); g.stroke(); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}
// origin = pistol grip (where the right hand holds), barrels along +Z, muzzle at z≈0.80, butt at z≈-0.36
export function makeShotgun() {
  const g = new THREE.Group(); g.name = 'shotgun';
  const steel = new THREE.MeshStandardMaterial({ color: 0x1b1d20, metalness: 0.85, roughness: 0.32 });
  const wood = new THREE.MeshStandardMaterial({ map: woodTex(), color: 0xb08060, roughness: 0.5, metalness: 0 });
  const add = (geo, mat, x, y, z, rx = 0, ry = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); m.rotation.set(rx, ry, rz); m.castShadow = true; g.add(m); return m; };
  for (const sx of [-0.0118, 0.0118]) { add(new THREE.CylinderGeometry(0.0115, 0.012, 0.68, 14), steel, sx, 0.032, 0.46, Math.PI / 2); add(new THREE.TorusGeometry(0.0085, 0.002, 6, 12), steel, sx, 0.032, 0.8); }
  add(new THREE.BoxGeometry(0.008, 0.006, 0.66), steel, 0, 0.046, 0.47);        // top rib
  add(new THREE.SphereGeometry(0.003, 6, 6), new THREE.MeshStandardMaterial({ color: 0xd8d0b0, metalness: 0.6, roughness: 0.3 }), 0, 0.052, 0.79); // bead sight
  add(new THREE.BoxGeometry(0.045, 0.052, 0.12), steel, 0, 0.022, 0.07);          // receiver
  add(new THREE.CylinderGeometry(0.006, 0.006, 0.05, 8), steel, 0, 0.052, 0.025, 0.6);   // top lever
  for (const sx of [-0.01, 0.01]) add(new THREE.BoxGeometry(0.006, 0.02, 0.012), steel, sx, 0.05, 0.005, -0.4); // hammers
  const fe = add(new THREE.CylinderGeometry(0.022, 0.019, 0.24, 12), wood, 0, 0.012, 0.27, Math.PI / 2); fe.scale.set(1.15, 1, 0.8);   // fore-end
  add(new THREE.TorusGeometry(0.018, 0.0028, 6, 14, Math.PI), steel, 0, -0.008, 0.04, 0, Math.PI / 2, Math.PI);  // trigger guard
  add(new THREE.BoxGeometry(0.004, 0.018, 0.004), steel, 0, -0.006, 0.045, 0.3);
  // stock: extruded side profile (y up, z forward), centred in x
  const s = new THREE.Shape();
  s.moveTo(0.012, 0.04); s.lineTo(-0.02, 0.035); s.bezierCurveTo(-0.06, -0.01, -0.07, -0.03, -0.1, -0.03);
  s.lineTo(-0.36, -0.035); s.lineTo(-0.372, -0.06); s.lineTo(-0.36, -0.15); s.bezierCurveTo(-0.25, -0.1, -0.12, -0.06, -0.04, -0.035);
  s.bezierCurveTo(-0.01, -0.02, 0.005, -0.02, 0.012, -0.01); s.lineTo(0.012, 0.04);
  const sg = new THREE.ExtrudeGeometry(s, { depth: 0.04, bevelEnabled: true, bevelThickness: 0.006, bevelSize: 0.006, bevelSegments: 2, curveSegments: 8 });
  sg.translate(0, 0, -0.02); sg.rotateY(-Math.PI / 2);    // shape x -> -z (back), extrude -> x
  const st = add(sg, wood, 0, 0, 0); st.scale.set(1, 1, 1);
  add(new THREE.BoxGeometry(0.05, 0.12, 0.012), new THREE.MeshStandardMaterial({ color: 0x141210, roughness: 0.8 }), 0, -0.09, -0.372, 0.06);  // butt pad
  g.userData.muzzle = new THREE.Vector3(0, 0.032, 0.82);
  return g;
}
export function makeTorch() {
  const g = new THREE.Group(); const m = new THREE.MeshStandardMaterial({ color: 0x2a2c2a, metalness: 0.6, roughness: 0.4 });
  const b = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.018, 0.16, 12), m); b.rotation.x = Math.PI / 2; g.add(b);
  const h = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.02, 0.05, 14), m); h.rotation.x = Math.PI / 2; h.position.z = 0.1; g.add(h);
  const lens = new THREE.Mesh(new THREE.CircleGeometry(0.027, 14), new THREE.MeshBasicMaterial({ color: 0xfff2d0 })); lens.position.z = 0.126; g.add(lens);
  const spot = new THREE.SpotLight(0xfff0d8, 0, 22, 0.42, 0.5, 1.3); spot.position.z = 0.12; spot.castShadow = false; g.add(spot); spot.target.position.set(0, 0, 3); g.add(spot.target);
  g.userData.spot = spot; return g;
}
export function buildStoryProps(scene) {
  const F = UPPER, P = {};
  // closet door (hinge at z 7.3, opens outward into the room)
  const hinge = new THREE.Group(); hinge.position.set(50.58, F, 7.3); scene.add(hinge);
  const dm = new THREE.MeshStandardMaterial({ color: 0x3b4a44, roughness: 0.7, metalness: 0.25 });
  const door = new THREE.Mesh(new THREE.BoxGeometry(0.045, 2.08, 0.92), dm); door.position.set(0, 1.04, 0.46); door.castShadow = door.receiveShadow = true; hinge.add(door);
  const knob = new THREE.Mesh(new THREE.SphereGeometry(0.03, 10, 8), new THREE.MeshStandardMaterial({ color: 0x8a8070, metalness: 0.8, roughness: 0.35 })); knob.position.set(-0.04, 1.0, 0.82); hinge.add(knob);
  P.door = hinge; P.setDoor = a => { hinge.rotation.y = a; };   // 0 closed, +1.6 open
  // the hero bulb: bare bulb on a cord + a down spot (shadowed only while the scene is on)
  const bulbMat = new THREE.MeshStandardMaterial({ color: 0x332a20, emissive: 0xffcf8a, emissiveIntensity: 0, roughness: 0.3 });
  const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.05, 14, 10), bulbMat); bulb.position.set(49.85, F + 2.95, 7.75); scene.add(bulb);
  const cord = new THREE.Mesh(new THREE.CylinderGeometry(0.005, 0.005, 0.4, 5), new THREE.MeshStandardMaterial({ color: 0x111111 })); cord.position.set(49.85, F + 3.2, 7.75); scene.add(cord);
  const spot = new THREE.SpotLight(0xffd6a0, 0, 9, 0.95, 0.55, 1.6); spot.position.copy(bulb.position); spot.target.position.set(49.6, F, 7.75); scene.add(spot, spot.target);
  spot.shadow.mapSize.set(1024, 1024); spot.shadow.bias = -0.0006; spot.shadow.camera.near = 0.2;
  P.bulb = v => { bulbMat.emissiveIntensity = v * 6; spot.intensity = v * 26; spot.castShadow = v > 0.01 || P.keepShadow; };
  P.bulb(0);
  // shotgun on the wall rack
  P.shotgun = makeShotgun(); P.shotgun.position.set(46.0, F + 1.63, 4.15); P.shotgun.rotation.set(0, Math.PI / 2, 0); scene.add(P.shotgun);
  P.rackPose = () => { scene.add(P.shotgun); P.shotgun.position.set(46.05, F + 1.63, 4.16); P.shotgun.rotation.set(0, Math.PI / 2, 0); };
  P.torch = makeTorch();
  // muzzle flash + sparks (CCTV fight)
  const fl = document.createElement('canvas'); fl.width = fl.height = 64; const fg = fl.getContext('2d'); const gr = fg.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, 'rgba(255,250,220,1)'); gr.addColorStop(0.3, 'rgba(255,190,90,0.8)'); gr.addColorStop(1, 'rgba(255,120,30,0)'); fg.fillStyle = gr; fg.fillRect(0, 0, 64, 64);
  const ftex = new THREE.CanvasTexture(fl);
  P.flashes = [0, 1, 2].map(() => { const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: ftex, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, opacity: 0 })); s.scale.set(0.7, 0.7, 1); scene.add(s); const l = new THREE.PointLight(0xffb060, 0, 9, 2); scene.add(l); return { s, l }; });
  const N = 90, sg = new THREE.BufferGeometry(); sg.setAttribute('position', new THREE.Float32BufferAttribute(new Float32Array(N * 3), 3));
  P.sparks = new THREE.Points(sg, new THREE.PointsMaterial({ color: 0xffd080, size: 0.07, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true }));
  P.sparks.frustumCulled = false; P.sparks.visible = false; scene.add(P.sparks);
  // stateless spark burst at point c, time since hit dt (seconds)
  P.sparkAt = (c, dt, seed = 1) => {
    const a = sg.attributes.position.array; P.sparks.visible = dt >= 0 && dt < 0.7; if (!P.sparks.visible) return;
    for (let i = 0; i < N; i++) { const h = k => { const s = Math.sin((i + 1) * 12.9898 * k + seed * 78.233) * 43758.5453; return s - Math.floor(s); };
      const vx = (h(1) - 0.5) * 5, vy = h(2) * 4 + 0.5, vz = (h(3) - 0.5) * 5; a[i * 3] = c.x + vx * dt; a[i * 3 + 1] = c.y + vy * dt - 4.9 * dt * dt; a[i * 3 + 2] = c.z + vz * dt; }
    sg.attributes.position.needsUpdate = true; P.sparks.material.opacity = 1 - dt / 0.7;
  };
  return P;
}
