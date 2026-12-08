// Post-processing + cheap volumetrics (original code, no third-party passes).
//   scene -> HalfFloat RT (+ depth)                                  (always)
//   volumetric pass @ 1/2 res: raymarch to scene depth, analytic in-scattering from
//     - the flashlight cone (with the same dirty-lens cookie modulation),
//     - moonlight shafts through the main-hall skylights,
//     - downlight cones of the hanging work lamps (failing / flickering),
//     - the nearest red rotating emergency beacon,
//     inside drifting noisy fog                                       (quality 'high')
//   bloom: bright pass @ 1/4 -> blur, @ 1/8 -> blur                   (quality 'high')
//   composite: ACES + exposure, deep-black toe / contrast, bloom + lens dirt, chromatic aberration,
//              vignette, film grain, radial zoom blur (jumpscare lunge), flash tint.
// Quality 'low' = scene RT + composite with grain/vignette/contrast only (no volumetrics, no bloom).
import * as THREE from 'three';

const FS_VERT = `varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }`;

function fsQuad(mat) { const m = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat); m.frustumCulled = false; const s = new THREE.Scene(); s.add(m); return { scene: s, mesh: m }; }

function lensDirtTexture() {
  const c = document.createElement('canvas'); c.width = c.height = 512; const g = c.getContext('2d');
  g.fillStyle = '#000'; g.fillRect(0, 0, 512, 512);
  let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let i = 0; i < 160; i++) {           // smudges and dust specks
    const x = rnd() * 512, y = rnd() * 512, r = 3 + rnd() * (i < 20 ? 60 : 14), a = 0.05 + rnd() * (i < 20 ? 0.12 : 0.35);
    const gr = g.createRadialGradient(x, y, 0, x, y, r); gr.addColorStop(0, `rgba(255,255,255,${a})`); gr.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = gr; g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.fill();
  }
  g.strokeStyle = 'rgba(255,255,255,0.08)'; g.lineWidth = 2;   // a couple of wipe streaks
  for (let i = 0; i < 6; i++) { g.beginPath(); const x = rnd() * 512, y = rnd() * 512; g.moveTo(x, y); g.bezierCurveTo(x + 60, y + 20, x + 120, y - 30, x + 200 * rnd(), y + 40 * rnd()); g.stroke(); }
  const t = new THREE.CanvasTexture(c); return t;
}

export class PostFX {
  constructor(renderer, scene, cam, { quality = 'high', noise } = {}) {
    this.r = renderer; this.scene = scene; this.cam = cam; this.quality = quality;
    this.exposure = 1.4; this.blur = 0; this.flash = new THREE.Color(0, 0, 0); this.flashA = 0; this.t = 0;
    this.fl = null; this.beacon = { pos: new THREE.Vector3(0, -100, 0), angle: 0, level: 0 };
    this.lampFlicker = new Float32Array(32).fill(1);
    this.noise = noise; this.dirt = lensDirtTexture();
    this._make();
  }
  _rt(w, h, depth = false, samples = 0) {
    const rt = new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, samples, depthBuffer: depth });
    if (depth) { rt.depthTexture = new THREE.DepthTexture(w, h); rt.depthTexture.type = THREE.UnsignedIntType; }
    rt.texture.minFilter = rt.texture.magFilter = THREE.LinearFilter; rt.texture.generateMipmaps = false; return rt;
  }
  _make() {
    const size = this.r.getDrawingBufferSize(new THREE.Vector2()); const W = Math.max(2, size.x), H = Math.max(2, size.y);
    this.W = W; this.H = H;
    this.rtScene = this._rt(W, H, true);
    this.rtVol = this._rt(W >> 1, H >> 1);
    this.rtB1 = this._rt(W >> 2, H >> 2); this.rtB1b = this._rt(W >> 2, H >> 2);
    this.rtB2 = this._rt(W >> 3, H >> 3); this.rtB2b = this._rt(W >> 3, H >> 3);
    const cam = this.cam;
    // ---- volumetric raymarch ----
    this.volU = {
      tDepth: { value: this.rtScene.depthTexture }, tNoise: { value: this.noise }, uTime: { value: 0 },
      uInvProj: { value: new THREE.Matrix4() }, uCamWorld: { value: new THREE.Matrix4() }, uCamPos: { value: new THREE.Vector3() },
      uFlPos: { value: new THREE.Vector3() }, uFlDir: { value: new THREE.Vector3(0, 0, -1) }, uFlOn: { value: 1 }, uFlCos: { value: Math.cos(THREE.MathUtils.degToRad(21)) },
      uBcPos: { value: new THREE.Vector3() }, uBcDir: { value: new THREE.Vector3(1, 0, 0) }, uBcOn: { value: 0 },
      uLampFl: { value: this.lampFlicker }, uSteps: { value: 10 }, uNear: { value: cam.near }, uFar: { value: cam.far },
    };
    this.volMat = new THREE.ShaderMaterial({
      uniforms: this.volU, vertexShader: FS_VERT, depthTest: false, depthWrite: false,
      fragmentShader: `precision highp float; varying vec2 vUv;
      uniform sampler2D tDepth, tNoise; uniform float uTime, uFlOn, uFlCos, uBcOn, uSteps, uNear, uFar; uniform float uLampFl[32];
      uniform mat4 uInvProj, uCamWorld; uniform vec3 uCamPos, uFlPos, uFlDir, uBcPos, uBcDir;
      float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
      float fogDensity(vec3 p){
        float n = texture2D(tNoise, p.xz * 0.045 + vec2(uTime * 0.004, p.y * 0.03)).r;
        float n2 = texture2D(tNoise, p.zx * 0.13 + vec2(-uTime * 0.01, p.y * 0.08)).g;
        float low = 1.0 + 0.8 * (1.0 - smoothstep(0.0, 3.0, p.y));   // heavier near the floor
        return (0.012 + 2.6 * smoothstep(0.38, 0.85, n) * (0.25 + n2)) * low;   // thin base, dense drifting patches
      }
      vec3 scatter(vec3 p){
        vec3 L = vec3(0.0);
        // flashlight cone
        vec3 d = p - uFlPos; float dl = length(d); float c = dot(d / max(dl, 1e-3), uFlDir);
        float cone = smoothstep(uFlCos, uFlCos + 0.035, c) * (0.8 + 0.4 * smoothstep(0.985, 0.998, c));
        L += vec3(0.95, 0.97, 1.0) * cone * uFlOn * 0.2 / (1.0 + dl * dl * 0.12) * smoothstep(0.4, 2.0, dl);
        // moonlight shafts through the skylights (main hall: x 24..80 step 8 width 6.6, z 22 & 38 depth 3; slanted)
        if (p.x > 20.0 && p.x < 84.0 && p.z > 12.0 && p.z < 48.0 && p.y < 15.9) {
          vec3 sd = normalize(vec3(0.32, 1.0, 0.18)); vec3 q = p + sd * ((15.95 - p.y) / sd.y);
          float cx = mod(q.x - 24.0, 8.0); float inx = smoothstep(0.7, 1.1, cx) * (1.0 - smoothstep(6.9, 7.3, cx));
          float zz = min(abs(q.z - 22.0), abs(q.z - 38.0)); float inz = 1.0 - smoothstep(1.2, 1.6, zz);
          float rx = step(24.0, q.x) * step(q.x, 80.0);
          float pane = smoothstep(0.06, 0.2, abs(fract((cx - 0.9) / 1.6) - 0.5)) * smoothstep(0.05, 0.18, abs(fract((q.z - 0.4) / 1.5) - 0.5));   // mullions split each skylight into separate beams
          L += vec3(0.32, 0.42, 0.62) * inx * inz * rx * pane * 0.4 * (0.6 + 0.4 * smoothstep(2.0, 12.0, p.y));
        }
        // hanging work-lamp cones (grid x 28..76 step 8, z 18/30/42, y 9.6)
        if (p.x > 24.0 && p.x < 80.0 && p.z > 12.0 && p.z < 48.0 && p.y < 9.6) {
          float ix = clamp(floor((p.x - 28.0) / 8.0 + 0.5), 0.0, 6.0); float lx = 28.0 + ix * 8.0;
          float iz = p.z < 24.0 ? 0.0 : (p.z < 36.0 ? 1.0 : 2.0); float lz = 18.0 + iz * 12.0;
          vec3 ld = p - vec3(lx, 9.45, lz); float ll = length(ld); float lc = -ld.y / max(ll, 1e-3);
          float fl = uLampFl[int(ix * 3.0 + iz)];
          L += vec3(1.0, 0.82, 0.55) * smoothstep(0.82, 0.92, lc) * fl * 0.3 / (1.0 + ll * ll * 0.08);
        }
        // nearest red rotating beacon: two opposed sweeping beams
        vec3 bd = p - uBcPos; float bl = length(bd); vec3 bn = bd / max(bl, 1e-3);
        float bc = abs(dot(bn, uBcDir));
        L += vec3(1.0, 0.08, 0.03) * smoothstep(0.88, 0.96, bc) * uBcOn * 0.9 / (0.5 + bl * bl * 0.2);
        L += vec3(1.0, 0.1, 0.04) * uBcOn * 0.12 / (0.2 + bl * bl * 2.0);   // glow around the lamp
        return L;
      }
      void main(){
        float z = texture2D(tDepth, vUv).x;
        vec4 ndc = vec4(vUv * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
        vec4 vp = uInvProj * ndc; vp /= vp.w;
        vec3 wp = (uCamWorld * vec4(vp.xyz, 1.0)).xyz;
        vec3 ro = uCamPos; vec3 rd = wp - ro; float tmax = min(length(rd), 26.0); rd = normalize(rd);
        float j = hash(gl_FragCoord.xy + fract(uTime) * 61.0);
        float dt = tmax / uSteps; vec3 acc = vec3(0.0); float trans = 1.0;
        for (int i = 0; i < 16; i++) {
          if (float(i) >= uSteps) break;
          float t = (float(i) + j) * dt; vec3 p = ro + rd * t;
          float dens = fogDensity(p) * 0.06;
          acc += trans * scatter(p) * dens * dt;
          trans *= exp(-dens * dt * 0.5);
        }
        gl_FragColor = vec4(acc, 1.0);
      }`,
    });
    this.qVol = fsQuad(this.volMat);
    // ---- bloom ----
    this.brightMat = new THREE.ShaderMaterial({ uniforms: { tSrc: { value: null }, uTh: { value: 1.6 } }, vertexShader: FS_VERT, depthTest: false, depthWrite: false,
      fragmentShader: `varying vec2 vUv; uniform sampler2D tSrc; uniform float uTh; void main(){ vec3 c = texture2D(tSrc, vUv).rgb; float l = max(c.r, max(c.g, c.b)); gl_FragColor = vec4(c * smoothstep(uTh, uTh * 2.2, l), 1.0); }` });
    this.blurMat = new THREE.ShaderMaterial({ uniforms: { tSrc: { value: null }, uDir: { value: new THREE.Vector2() } }, vertexShader: FS_VERT, depthTest: false, depthWrite: false,
      fragmentShader: `varying vec2 vUv; uniform sampler2D tSrc; uniform vec2 uDir;
        void main(){ vec3 c = texture2D(tSrc, vUv).rgb * 0.227; c += texture2D(tSrc, vUv + uDir * 1.385).rgb * 0.316; c += texture2D(tSrc, vUv - uDir * 1.385).rgb * 0.316;
          c += texture2D(tSrc, vUv + uDir * 3.23).rgb * 0.07; c += texture2D(tSrc, vUv - uDir * 3.23).rgb * 0.07; gl_FragColor = vec4(c, 1.0); }` });
    this.qBright = fsQuad(this.brightMat); this.qBlur = fsQuad(this.blurMat);
    // ---- composite ----
    this.compU = {
      tScene: { value: this.rtScene.texture }, tVol: { value: this.rtVol.texture }, tB1: { value: this.rtB1.texture }, tB2: { value: this.rtB2.texture }, tDirt: { value: this.dirt },
      uExp: { value: this.exposure }, uTime: { value: 0 }, uHigh: { value: 1 }, uBlur: { value: 0 }, uFlash: { value: new THREE.Vector4(0, 0, 0, 0) }, uRes: { value: new THREE.Vector2(this.W, this.H) },
      uCA: { value: 1.0 }, uGrain: { value: 0.055 }, uVig: { value: 1.0 },
    };
    this.compMat = new THREE.ShaderMaterial({ uniforms: this.compU, vertexShader: FS_VERT, depthTest: false, depthWrite: false,
      fragmentShader: `precision highp float; varying vec2 vUv;
      uniform sampler2D tScene, tVol, tB1, tB2, tDirt; uniform float uExp, uTime, uHigh, uBlur, uCA, uGrain, uVig; uniform vec4 uFlash; uniform vec2 uRes;
      vec3 RRTAndODTFit(vec3 v){ vec3 a = v * (v + 0.0245786) - 0.000090537; vec3 b = v * (0.983729 * v + 0.4329510) + 0.238081; return a / b; }
      vec3 aces(vec3 c){ const mat3 I = mat3(vec3(0.59719,0.07600,0.02840), vec3(0.35458,0.90834,0.13383), vec3(0.04823,0.01566,0.83777));
        const mat3 O = mat3(vec3(1.60475,-0.10208,-0.00327), vec3(-0.53108,1.10813,-0.07276), vec3(-0.07367,-0.00605,1.07602));
        c *= 1.0 / 0.6; c = I * c; c = RRTAndODTFit(c); c = O * c; return clamp(c, 0.0, 1.0); }
      vec3 toSRGB(vec3 c){ return mix(c * 12.92, 1.055 * pow(c, vec3(1.0/2.4)) - 0.055, step(0.0031308, c)); }
      float hash(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233)) + uTime * 7.31) * 43758.5453); }
      vec3 sampleScene(vec2 uv){
        vec2 d = uv - 0.5; float r2 = dot(d, d);
        vec2 off = d * r2 * 0.012 * uCA;              // chromatic aberration grows toward the edges
        vec3 c; c.r = texture2D(tScene, uv - off).r; c.g = texture2D(tScene, uv).g; c.b = texture2D(tScene, uv + off).b;
        if (uHigh > 0.5) { vec3 v = texture2D(tVol, uv).rgb; c += v * v / (v + 0.02); }   // soft knee: faint haze is crushed, beams stay, shadows stay black
        return c;
      }
      void main(){
        vec2 uv = vUv; vec3 c;
        if (uBlur > 0.001) {                           // radial zoom blur toward the centre (jumpscare lunge)
          c = vec3(0.0); vec2 d = (uv - 0.5) * uBlur * 0.09;
          for (int i = 0; i < 8; i++) c += sampleScene(uv - d * float(i) / 7.0);
          c /= 8.0;
        } else c = sampleScene(uv);
        if (uHigh > 0.5) {
          vec3 b = texture2D(tB1, uv).rgb * 0.7 + texture2D(tB2, uv).rgb * 0.9;
          c += b * 0.55;
          c += b * texture2D(tDirt, uv).r * 2.2;       // lens dirt lights up where bloom is
        }
        c *= uExp;
        c = aces(c);
        c = pow(c, vec3(1.2));                       // deeper toe: crush near-blacks a little
        c = mix(c, uFlash.rgb, uFlash.a);
        vec2 q = uv - 0.5; q.x *= uRes.x / uRes.y; float v = 1.0 - smoothstep(0.35, 1.05, length(q)) * 0.72 * uVig;
        c *= v;
        vec3 s = toSRGB(c);
        float g = hash(uv * uRes) - 0.5;
        s += g * uGrain * (1.0 - 0.6 * s);            // film grain, stronger in the shadows
        gl_FragColor = vec4(s, 1.0);
      }` });
    this.qComp = fsQuad(this.compMat);
    this.fsCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
  }
  setSize() {
    for (const k of ['rtScene', 'rtVol', 'rtB1', 'rtB1b', 'rtB2', 'rtB2b']) this[k].dispose();
    this._make();
  }
  setQuality(q) { this.quality = q; }
  _pass(q, rt) { this.r.setRenderTarget(rt); this.r.render(q.scene, this.fsCam); }
  render(dt = 1 / 60) {
    const r = this.r, cam = this.cam; this.t += dt;
    const size = r.getDrawingBufferSize(new THREE.Vector2());
    if (size.x !== this.W || size.y !== this.H) this.setSize();
    const tm = r.toneMapping; r.toneMapping = THREE.NoToneMapping;
    r.info.autoReset = false; r.info.reset();
    r.setRenderTarget(this.rtScene); r.render(this.scene, cam);
    const high = this.quality === 'high';
    if (high) {
      const U = this.volU; U.uTime.value = this.t;
      U.uInvProj.value.copy(cam.projectionMatrixInverse); U.uCamWorld.value.copy(cam.matrixWorld); U.uCamPos.value.setFromMatrixPosition(cam.matrixWorld);
      if (this.fl) { U.uFlPos.value.copy(this.fl.rig.position); U.uFlDir.value.copy(this.fl.dir); U.uFlOn.value = this.fl.on ? this.fl.k ?? 1 : 0; }
      U.uBcPos.value.copy(this.beacon.pos); U.uBcDir.value.set(Math.cos(this.beacon.angle), -0.12, Math.sin(this.beacon.angle)).normalize(); U.uBcOn.value = this.beacon.level;
      this._pass(this.qVol, this.rtVol);
      this.brightMat.uniforms.tSrc.value = this.rtScene.texture; this._pass(this.qBright, this.rtB1);
      const bl = (src, dst, w, h, x, y) => { this.blurMat.uniforms.tSrc.value = src.texture; this.blurMat.uniforms.uDir.value.set(x / w, y / h); this._pass(this.qBlur, dst); };
      bl(this.rtB1, this.rtB1b, this.rtB1.width, this.rtB1.height, 1, 0); bl(this.rtB1b, this.rtB1, this.rtB1.width, this.rtB1.height, 0, 1);
      bl(this.rtB1, this.rtB2b, this.rtB2.width, this.rtB2.height, 1, 0); bl(this.rtB2b, this.rtB2, this.rtB2.width, this.rtB2.height, 0, 1);
      bl(this.rtB2, this.rtB2b, this.rtB2.width, this.rtB2.height, 1.5, 0); bl(this.rtB2b, this.rtB2, this.rtB2.width, this.rtB2.height, 0, 1.5);
    }
    const C = this.compU; C.uExp.value = this.exposure; C.uTime.value = this.t % 100; C.uHigh.value = high ? 1 : 0; C.uBlur.value = this.blur;
    C.uFlash.value.set(this.flash.r, this.flash.g, this.flash.b, this.flashA); C.uRes.value.set(this.W, this.H); C.uCA.value = high ? 1 : 0;
    r.setRenderTarget(null); r.render(this.qComp.scene, this.fsCam);
    r.toneMapping = tm;
  }
}
