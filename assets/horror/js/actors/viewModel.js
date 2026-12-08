// First-person view model: right forearm + hand from Quaternius Universal Base Characters (CC0), posed in bpy
// around our own flashlight model, with a worn work-suit sleeve over the cut. hand.glb is exported already
// framed in view space (camera at the origin), so the group simply follows the camera / lagging beam.
// socket_item / socket_pistol / socket_phone let later hours swap the held item.
import * as THREE from 'three';
import { loadGLB } from '../world/models.js';

const TL = new THREE.TextureLoader();
function tex(url, srgb = false, rep = 1) {
  const t = TL.load(url); if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rep, rep); t.anisotropy = 4; return t;
}

function handMaterials() {
  const skin = new THREE.MeshPhysicalMaterial({
    map: tex('tex/skin_c.jpg', true), normalMap: tex('tex/skin_n.jpg'), roughnessMap: tex('tex/skin_orm.jpg'),
    color: 0xfff6f2, roughness: 0.9, metalness: 0, normalScale: new THREE.Vector2(0.8, 0.8),
    // cheap subsurface look: a warm sheen lobe at grazing angles so the skin doesn't read as plastic
    sheen: 0.3, sheenColor: new THREE.Color(0xd8907c), sheenRoughness: 0.6,
  });
  const sleeve = new THREE.MeshStandardMaterial({ map: tex('tex/fabric_c.jpg', true, 3), normalMap: tex('tex/fabric_n.jpg', false, 3), roughnessMap: tex('tex/fabric_orm.jpg', false, 3), color: 0x8a909a, roughness: 1, metalness: 0 });
  const scratch = tex('tex/steel_orm.jpg', false, 2), scratchN = tex('tex/steel_n.jpg', false, 2);
  const body = new THREE.MeshStandardMaterial({ color: 0x26282c, roughness: 0.5, metalness: 0.55, roughnessMap: scratch, normalMap: scratchN });
  const knurl = new THREE.MeshStandardMaterial({ color: 0x131416, roughness: 0.7, metalness: 0.7, flatShading: true });
  const bezel = new THREE.MeshStandardMaterial({ color: 0x46484c, roughness: 0.45, metalness: 1, roughnessMap: scratch });
  const rubber = new THREE.MeshStandardMaterial({ color: 0x0c0c0c, roughness: 0.9, metalness: 0 });
  const refl = new THREE.MeshStandardMaterial({ color: 0xb8bcc2, roughness: 0.15, metalness: 1 });
  const lens = new THREE.MeshBasicMaterial({ color: 0xfff6e8, toneMapped: false });
  return { skin, sleeve, fl_body: body, fl_knurl: knurl, fl_bezel: bezel, fl_rubber: rubber, fl_refl: refl, lens };
}

// lens centre in view space (matches LENS_AT in tools/bpy/build_hand_ubc.py, converted Blender -> three)
export const LENS_VIEW = new THREE.Vector3(0.105, -0.105, -0.36);

export async function buildViewModel(scene, camera) {
  const group = new THREE.Group(); group.name = 'viewModel'; scene.add(group);
  const pivot = new THREE.Group(); group.add(pivot);
  // dedicated view-model lighting (layer 1): cool key from the upper left, faint warm fill from the beam's bounce
  const key = new THREE.DirectionalLight(0xc8d4ff, 0.55); key.position.set(-0.6, 0.8, 0.3); key.target.position.set(0.1, -0.1, -0.3);
  const fill = new THREE.PointLight(0xffd8c0, 0.14, 1.2, 2); fill.position.set(-0.08, 0.08, -0.04); // near the eye: no hot spot on the flashlight head
  const rim = new THREE.PointLight(0x9fb4ff, 0.2, 1.6, 2); rim.position.set(0.55, 0.3, -0.85); // cold edge along the barrel so the body reads as a cylinder
  for (const l of [key, key.target, fill, rim]) { group.add(l); l.layers.set(1); }
  group.layers.set(1);
  camera.layers.enable(1);

  let model = null, socket = null, lensGlow = null;
  const grip = new THREE.Vector3(0.13, -0.128, -0.25);
  try {
    const gltf = await loadGLB('models/hand.glb');
    model = gltf.scene;
    const M = handMaterials();
    model.traverse(o => {
      o.layers.set(1); o.castShadow = o.receiveShadow = false;
      if (o.isMesh) {
        const pick = m => M[(m.name || '').split('.')[0]] || m;
        o.material = Array.isArray(o.material) ? o.material.map(pick) : pick(o.material);
        o.frustumCulled = true;
      }
      if (o.name === 'socket_item') socket = o;
    });
    if (socket) grip.copy(socket.getWorldPosition(new THREE.Vector3()));
    // pivot at the grip so poses rotate around the fist, not the camera
    model.position.copy(grip).negate(); pivot.position.copy(grip); pivot.add(model);
    // soft additive glow on the lens (fake bloom)
    const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d'), gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    gr.addColorStop(0, 'rgba(255,250,235,1)'); gr.addColorStop(0.25, 'rgba(255,240,210,0.55)'); gr.addColorStop(1, 'rgba(255,230,200,0)');
    g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
    lensGlow = new THREE.Sprite(new THREE.SpriteMaterial({ map: new THREE.CanvasTexture(c), blending: THREE.AdditiveBlending, depthWrite: false, depthTest: false, transparent: true, fog: false, toneMapped: false }));
    // no lens sprite any more: the emissive lens + bloom in post.js reads better (a depth-less sprite showed through the body)
    lensGlow = null;
  } catch (e) { console.warn('hand glb failed', e); }

  const held = { flashlight: true, pistol: false, phone: false };
  let pose = 'normal';
  const showHeld = name => {
    held.flashlight = name === 'flashlight'; held.pistol = name === 'pistol'; held.phone = name === 'phone';
    if (socket) socket.visible = held.flashlight; if (lensGlow) lensGlow.visible = held.flashlight;
  };
  showHeld('flashlight');
  const applyPose = () => {
    if (pose === 'closeup') { pivot.position.set(0.035, -0.075, -0.29); pivot.rotation.set(0.32, 0.95, 0.18); }
    else { pivot.position.copy(grip); pivot.rotation.set(0, 0, 0); }
  };
  applyPose();
  const e = new THREE.Euler(0, 0, 0, 'YXZ');
  return {
    group, socket, held, showHeld, lensView: LENS_VIEW, model, pivot, grip,
    setPose(p) { pose = p || 'normal'; applyPose(); },
    update(cam, fl, bob, t) {
      group.position.copy(cam.position);
      e.setFromQuaternion(fl.q, 'YXZ');
      e.z += Math.sin(t * 1.3) * 0.010 + bob * Math.cos(t * 7) * 0.012;
      e.x += Math.sin(t * 2.1) * 0.006 + bob * Math.abs(Math.sin(t * 8)) * 0.018;
      group.quaternion.setFromEuler(e);
      if (lensGlow) lensGlow.material.opacity = fl.on ? 0.9 : 0.0;
    },
  };
}
