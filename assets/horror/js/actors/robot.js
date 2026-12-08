// Visual robot: loads the original bpy mesh, plays walk/run/idle/roar, adds a procedural limp/jerk,
// sparks on the damaged arm, and visibility-gated footsteps / running sounds (spec).
import * as THREE from 'three';
import { loadGLB, applySharedPBR } from '../world/models.js';
import { heightAt } from '../world/factoryLayout.js';
import { loop, oneShot, whenAudio } from '../core/audio.js';

export class Robot {
  constructor(scene, kitMats) {
    this.scene = scene; this.kitMats = kitMats;
    this.group = new THREE.Group(); this.group.name = 'robot'; this.group.visible = false; scene.add(this.group);
    this.pos = new THREE.Vector3(56, 0, 70); this.yaw = 0; this.speed = 0; this.desiredSpeed = 0;
    this.state = 'absent'; this.ready = false;
    this.mixer = null; this.actions = {}; this.current = null;
    this.sparkAt = new THREE.Vector3(); this.hasSpark = false;
    this.jumpscareCam = null; this.head = new THREE.Vector3(); this.chest = new THREE.Vector3();
    this.visibleLit = false; this.seenTimer = 0; this.stepAcc = 0; this.jerkT = 0;
    this._headTmp = new THREE.Vector3(); this._eyeTmp = new THREE.Vector3();
    this.footSnd = null; this.runSnd = null; this._frustum = new THREE.Frustum(); this._proj = new THREE.Matrix4();
    this._ray = new THREE.Raycaster(); this._up = new THREE.Vector3(0, 1, 0);
  }
  async load() {
    const gltf = await loadGLB('models/robot.glb');
    applySharedPBR(gltf.scene, this.kitMats, { robot: true });
    // scale already in metres
    this.model = gltf.scene; this.group.add(this.model);
    // the model's face points +Z (Blender -Y); the AI's forward is -Z at yaw 0 -> turn the model to match
    // (before this the robot walked and chased back-first)
    this.model.rotation.y = Math.PI;
    this.mixer = new THREE.AnimationMixer(this.model);
    for (const clip of gltf.animations) {
      const a = this.mixer.clipAction(clip); a.enabled = true;
      const n = clip.name.toLowerCase(); this.actions[n] = a;
      if (n === 'roar') { a.setLoop(THREE.LoopOnce, 0); a.clampWhenFinished = true; }
    }
    this.model.traverse(o => {
      if (o.name.includes('spark')) { (this.sparkNodes ||= []).push(o); this.sparkNode = o; this.hasSpark = true; }
      if (o.isBone && o.name === 'head') this.headBone = o;
      if (o.name === 'jumpscare_cam' || o.name.includes('jumpscare')) this.jumpscareCam = o;
      if (o.name === 'eye_red' || o.name.endsWith('eye_red') || o.name === 'eyeRed') this.eyeRed = o;
      if (o.name === 'eye_dead' || o.name.endsWith('eye_dead')) this.eyeDead = o;
      if (o.name === 'brow' || o.name.endsWith('brow')) this.brow = o;
    });
    this._makeSparks();
    this._makeEyeGlow();
    this.backLight = new THREE.PointLight(0x7088b8, 0, 7, 1.6); this.backLight.castShadow = false; this.scene.add(this.backLight);
    whenAudio(() => {
      this.footSnd = loop('botStep', 0, this.group, { max: 28, ref: 2 }); if (this.footSnd) this.footSnd.setVolume(0);
      this.runSnd = loop('botRun', 0, this.group, { max: 30, ref: 2.5 }); if (this.runSnd) this.runSnd.setVolume(0);
    });
    this.ready = true; this.play('idle');
    return this;
  }
  // Fake bloom for the one live eye: a small additive halo that follows the head bone (eye meshes are skinned,
  // so their bind-pose bbox does not move with the animation).
  _makeEyeGlow() {
    this.model.updateMatrixWorld(true);
    if (this.headBone && this.eyeRed) {
      this.eyeLocalR = this.headBone.worldToLocal(this.meshCenter(this.eyeRed, new THREE.Vector3()));
      if (this.eyeDead) this.eyeLocalD = this.headBone.worldToLocal(this.meshCenter(this.eyeDead, new THREE.Vector3()));
    }
    const c = document.createElement('canvas'); c.width = c.height = 64; const g = c.getContext('2d');
    const gr = g.createRadialGradient(32, 32, 0, 32, 32, 32);
    gr.addColorStop(0, 'rgba(255,220,200,1)'); gr.addColorStop(0.12, 'rgba(255,40,20,0.9)'); gr.addColorStop(0.4, 'rgba(200,0,0,0.25)'); gr.addColorStop(1, 'rgba(120,0,0,0)');
    g.fillStyle = gr; g.fillRect(0, 0, 64, 64);
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace;
    this.eyeGlow = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, fog: false, toneMapped: false }));
    this.eyeGlow.scale.set(0.16, 0.045, 1); this.eyeGlow.renderOrder = 5; this.scene.add(this.eyeGlow);
    this.eyeGlow.visible = false;
  }
  _updateEyeGlow() {
    if (!this.eyeGlow) return;
    this.eyeGlow.visible = this.group.visible && !!this.eyeLocalR;
    if (!this.eyeGlow.visible) return;
    this.headBone.updateWorldMatrix(true, false);
    this.eyeGlow.position.copy(this.eyeLocalR).applyMatrix4(this.headBone.matrixWorld);
    const f = 0.85 + 0.15 * Math.sin(performance.now() * 0.013) * Math.sin(performance.now() * 0.0031);
    this.eyeGlow.material.opacity = f;
    // keep the slit glint readable far away (a few pixels minimum), like a real point light flare
    if (this._camPos) { const d = this.eyeGlow.position.distanceTo(this._camPos); const k = Math.max(1, d / 2.5); this.eyeGlow.scale.set(0.16 * k, 0.05 * k, 1); }
  }
  _makeSparks() {
    const N = 40; this.spk = { p: new Float32Array(N * 3), v: new Float32Array(N * 3), life: new Float32Array(N), N };
    for (let i = 0; i < N; i++) this.spk.life[i] = -1;
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(this.spk.p, 3));
    g.setAttribute('life', new THREE.BufferAttribute(this.spk.life, 1));
    const mat = new THREE.PointsMaterial({ color: 0xffc070, size: 0.05, transparent: true, opacity: 0.9, depthWrite: false });
    this.sparkPts = new THREE.Points(g, mat); this.sparkPts.frustumCulled = false; this.scene.add(this.sparkPts);
  }
  play(name, fade = 0.25) {
    const a = this.actions[name]; if (!a || this.current === a) return;
    if (this.current) this.current.fadeOut(fade);
    a.reset().fadeIn(fade).play(); this.current = a; this.clip = name;
  }
  place(x, z, yaw) { this.pos.set(x, heightAt(x, z), z); this.yaw = yaw; this._apply(); }
  hide() { this.group.visible = false; this.state = 'absent'; this._mute(); if (this.eyeGlow) this.eyeGlow.visible = false; }
  show() { this.group.visible = true; }
  _mute() { if (this.footSnd) this.footSnd.setVolume(0); if (this.runSnd) this.runSnd.setVolume(0); }
  _apply() {
    this.group.position.copy(this.pos); this.group.rotation.y = this.yaw;
    this.chest.set(0, 1.55, 0).applyQuaternion(this.group.quaternion).add(this.pos);
    this.headWorld(this.head);
  }
  // Geometry-center in world space (mesh origins are often at the armature root after glTF export).
  meshCenter(mesh, target) {
    if (!mesh) return null;
    mesh.updateWorldMatrix(true, false);
    const g = mesh.geometry;
    if (g && !g.boundingBox) g.computeBoundingBox();
    if (!g || !g.boundingBox) { mesh.getWorldPosition(target); return target; }
    g.boundingBox.getCenter(target);
    target.applyMatrix4(mesh.matrixWorld);
    return target;
  }
  headWorld(target = this.head) {
    if (this.headBone && this.eyeLocalR && !this.eyeLocalD) {
      this.headBone.updateWorldMatrix(true, false);
      return target.copy(this.eyeLocalR).applyMatrix4(this.headBone.matrixWorld);
    }
    if (this.headBone && this.eyeLocalR && this.eyeLocalD) {
      this.headBone.updateWorldMatrix(true, false);
      this._eyeTmp.copy(this.eyeLocalR).applyMatrix4(this.headBone.matrixWorld);
      this._headTmp.copy(this.eyeLocalD).applyMatrix4(this.headBone.matrixWorld);
      return target.copy(this._eyeTmp).lerp(this._headTmp, 0.45);
    }
    if (this.eyeRed && this.eyeDead) {
      this.meshCenter(this.eyeRed, this._eyeTmp);
      this.meshCenter(this.eyeDead, this._headTmp);
      return target.copy(this._eyeTmp).lerp(this._headTmp, 0.4);
    }
    if (this.eyeRed) return this.meshCenter(this.eyeRed, target);
    if (this.brow) return this.meshCenter(this.brow, target);
    return target.copy(this.pos).add(this._headTmp.set(0, 2.55, 0).applyQuaternion(this.group.quaternion));
  }
  // Unnatural motion: the clip stutters (freezes dead still, then catches up too fast) and the head snaps to
  // new angles and holds them, like a machine whose servos jump. Applied on top of the baked clips.
  _unnatural(dt) {
    const u = this._u || (this._u = { freeze: 0, catchup: 0, next: 2 + Math.random() * 3, hs: new THREE.Vector3(), ht: new THREE.Vector3(), hnext: 1 });
    const running = this.clip === 'run';
    u.next -= dt; u.hnext -= dt;
    if (!running && u.next <= 0) { u.freeze = 0.18 + Math.random() * 0.5; u.catchup = u.freeze; u.next = 1.8 + Math.random() * 3.5; }
    let mdt = dt;
    if (u.freeze > 0) { u.freeze -= dt; mdt = 0; }
    else if (u.catchup > 0) { u.catchup -= dt; mdt = dt * 2.0; }
    this.mixer && this.mixer.update(mdt);
    if (u.hnext <= 0) {
      if (running) u.ht.set(-0.1, 0, 0);
      else if (Math.random() < 0.35) u.ht.set(0, 0, 0);
      else u.ht.set((Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 0.9, (Math.random() - 0.5) * 1.1);
      u.hnext = running ? 0.6 : 0.7 + Math.random() * 2.8;
    }
    u.hs.lerp(u.ht, 1 - Math.exp(-dt / 0.035));   // ~2-frame snap
    if (this.headBone) { this.headBone.rotation.x += u.hs.x; this.headBone.rotation.y += u.hs.y; this.headBone.rotation.z += u.hs.z; }
    // cold backlight behind the robot (relative to the player) so it reads as a silhouette against the hall
    if (this.backLight) {
      const on = this.group.visible;
      this.backLight.intensity = on ? 7 : 0;
      if (on && this._camPos) {
        const d = this._tmpB || (this._tmpB = new THREE.Vector3());
        d.copy(this.pos).sub(this._camPos); d.y = 0; const L = d.length() || 1; d.multiplyScalar(1 / L);
        this.backLight.position.copy(this.pos).addScaledVector(d, 1.3).add(this._up.clone().multiplyScalar(2.3));
      }
    }
  }
  // Visibility rule: in the camera frustum, not blocked by a wall, AND lit by the flashlight cone.
  isVisibleLit(cam, fl, occluders) {
    if (!this.group.visible) return false;
    this._proj.multiplyMatrices(cam.projectionMatrix, cam.matrixWorldInverse);
    this._frustum.setFromProjectionMatrix(this._proj);
    if (!this._frustum.containsPoint(this.chest) && !this._frustum.containsPoint(this.head)) return false;
    const origin = cam.position, dir = this.chest.clone().sub(origin), dist = dir.length(); dir.multiplyScalar(1 / dist);
    this._ray.set(origin, dir); this._ray.far = dist - 0.25;
    const hits = this._ray.intersectObjects(occluders, true);
    if (hits.length) return false;
    if (!fl.on) return false;
    const to = this.chest.clone().sub(fl.rig.position); const d = to.length(); if (d < 0.2 || d > 20) return false;
    return to.normalize().dot(fl.dir) > fl.cosCone;
  }
  update(dt, cam, fl, occluders, chasing) {
    if (!this.ready) return;
    this._camPos = cam.position;
    // move
    const h = heightAt(this.pos.x, this.pos.z);
    this.pos.y += (h - this.pos.y) * (1 - Math.exp(-dt / 0.08));
    this.speed += (this.desiredSpeed * (this.speedMult ?? 1) - this.speed) * (1 - Math.exp(-dt / 0.25));
    if (this.speed > 0.05) {
      this.pos.x += -Math.sin(this.yaw) * this.speed * dt;
      this.pos.z += -Math.cos(this.yaw) * this.speed * dt;
    }
    // procedural limp / jerk on the model (additive rotation)
    this.jerkT += dt;
    if (this.model) {
        // tiny body tremor only; the unnatural motion comes from stutter + head snaps below
      this.model.rotation.z = Math.sin(this.jerkT * 23.0) * 0.004;
    }
    this._unnatural(dt);
    this._apply();
    // sparks
    if (this.hasSpark && this.sparkNode) {
      this._sparkPick = ((this._sparkPick || 0) + 1) % this.sparkNodes.length;
      const sn = this.sparkNodes[this._sparkPick];
      sn.updateWorldMatrix(true, false);
      sn.getWorldPosition(this.sparkAt);
    } else {
      this.sparkAt.set(-0.5, 1.4, 0).applyQuaternion(this.group.quaternion).add(this.pos);
    }
    this._updateSparks(dt);
    this._updateEyeGlow();
    // visibility-gated audio
    this.visibleLit = this.isVisibleLit(cam, fl, occluders);
    if (this.visibleLit) this.seenTimer += dt; else this.seenTimer = 0;
    const hear = !this.silent && this.visibleLit && this.group.visible && this.state !== 'absent';
    if (this.footSnd) {
      const stepping = hear && this.speed > 0.3 && !chasing;
      this.footSnd.setVolume(stepping ? Math.min(1, this.speed / 2) * 0.9 : 0);
      if (stepping) this.footSnd.setPlaybackRate(0.85 + this.speed * 0.08);
    }
    if (this.runSnd) this.runSnd.setVolume(hear && chasing && this.speed > 0.4 ? 1 : 0);
  }
  _updateSparks(dt) {
    const s = this.spk;
    // occasional short bursts from the severed neck cables, not a constant fountain
    this._burstT = (this._burstT ?? 2) - dt; let emit = 0;
    if (this.group.visible && this._burstT <= 0) { emit = 6 + Math.floor(Math.random() * 10); this._burstT = 1.2 + Math.random() * 3.5; }
    for (let i = 0; i < s.N; i++) {
      if (s.life[i] < 0) {
        if (emit >= 1) { emit -= 1; s.life[i] = 0; s.p[i*3]=this.sparkAt.x; s.p[i*3+1]=this.sparkAt.y; s.p[i*3+2]=this.sparkAt.z;
          s.v[i*3]=(Math.random()-0.5)*2; s.v[i*3+1]=1+Math.random()*2; s.v[i*3+2]=(Math.random()-0.5)*2; }
        continue;
      }
      s.life[i] += dt / 0.35; if (s.life[i] > 1) { s.life[i] = -1; continue; }
      s.v[i*3+1] -= 8 * dt;
      s.p[i*3]+=s.v[i*3]*dt; s.p[i*3+1]+=s.v[i*3+1]*dt; s.p[i*3+2]+=s.v[i*3+2]*dt;
    }
    this.sparkPts.geometry.attributes.position.needsUpdate = true;
  }
}
