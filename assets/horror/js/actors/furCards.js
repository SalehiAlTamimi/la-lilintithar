// Procedural strand cards for beards / moustaches / ushanka fur.
// Built at load time from the inner shell layer of a garment (tools/humans/garments.py): every card is a tapered,
// slightly gravity-bent quad strip rooted on the surface, skinned to the same bones and carrying the same
// face morphs (visemes) as the shell vertex it grows from. Rendered in two passes (opaque core + soft blended
// fringe) with a generated soft strand-clump texture -> dense, soft, voluminous silhouette, no cut-out edges.
import * as THREE from 'three';

let CLUMP = null;
function clumpTexture() {
  if (CLUMP) return CLUMP;
  const W = 128, H = 256, c = document.createElement('canvas'); c.width = W; c.height = H;
  const g = c.getContext('2d'); g.clearRect(0, 0, W, H);
  let s = 7; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  // root at the bottom (v = 0 -> canvas y = H), tips at the top
  for (let i = 0; i < 64; i++) {
    const x0 = W * (0.08 + 0.84 * rnd()), len = H * (0.55 + 0.45 * rnd()), bend = (rnd() - 0.5) * W * 0.35;
    const w0 = 1.5 + rnd() * 2.4, br = 150 + rnd() * 105, steps = 26;
    for (let k = 0; k < steps; k++) {
      const a = k / steps, b = (k + 1) / steps;
      const xa = x0 + bend * a * a, xb = x0 + bend * b * b, ya = H - len * a, yb = H - len * b;
      g.strokeStyle = `rgba(${br | 0},${br | 0},${br | 0},${(1 - a * a) * 0.95})`; g.lineWidth = w0 * (1 - a * 0.85);
      g.beginPath(); g.moveTo(xa, ya); g.lineTo(xb, yb); g.stroke();
    }
  }
  // dense soft root mass so the base of each clump reads as volume
  const gr = g.createLinearGradient(0, H, 0, H * 0.55); gr.addColorStop(0, 'rgba(110,110,110,0.55)'); gr.addColorStop(1, 'rgba(90,90,90,0)');
  g.globalCompositeOperation = 'destination-over'; g.fillStyle = gr; g.fillRect(W * 0.2, H * 0.6, W * 0.6, H * 0.4);
  CLUMP = new THREE.CanvasTexture(c); CLUMP.colorSpace = THREE.SRGBColorSpace; CLUMP.anisotropy = 4;
  return CLUMP;
}

// opts: { count, len:[a,b] (m), wid:[a,b] (m), out (normal weight), down (gravity), wild (jitter), ps (metres per geometry unit) }
export function buildFurCards(mesh, opts) {
  const G = mesh.geometry, P = G.attributes.position, Nn = G.attributes.normal, SH = G.attributes.shell;
  const SI = G.attributes.skinIndex, SW = G.attributes.skinWeight, idx = G.index;
  const ps = opts.ps, inv = 1 / ps;
  const tri = idx ? idx.count / 3 : P.count / 3, sX = i => SH ? SH.getX(i) : 0, sY = i => SH ? SH.getY(i) : 1, vi = (t, k) => idx ? idx.getX(t * 3 + k) : t * 3 + k;
  // inner-layer triangles with their coverage, area-weighted
  const T = [], wts = []; let tot = 0, l0 = 1; for (let i = 0; i < P.count; i++) l0 = Math.min(l0, sX(i)); const lt = l0 + 0.03;
  const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), e1 = new THREE.Vector3(), e2 = new THREE.Vector3();
  for (let t = 0; t < tri; t++) {
    const i0 = vi(t, 0), i1 = vi(t, 1), i2 = vi(t, 2);
    if (sX(i0) > lt || sX(i1) > lt || sX(i2) > lt) continue;
    const cv = (sY(i0) + sY(i1) + sY(i2)) / 3; if (cv < 0.08) continue;
    a.fromBufferAttribute(P, i0); b.fromBufferAttribute(P, i1); c.fromBufferAttribute(P, i2);
    const ar = e1.subVectors(b, a).cross(e2.subVectors(c, a)).length() * 0.5 * ps * ps;
    const w = ar * (opts.edge ? 0.45 + 0.55 * cv : Math.pow(cv, 0.7)); tot += w; T.push([i0, i1, i2, cv]); wts.push(tot);
  }
  if (!T.length) return null;
  let s = opts.seed || 11; const rnd = () => (s = (s * 16807) % 2147483647) / 2147483647;
  const n = opts.count, SEG = 3, VPC = (SEG + 1) * 2;
  const nor = new Float32Array(n * VPC * 3), pos = new Float32Array(n * VPC * 3), uv = new Float32Array(n * VPC * 2), sh = new Float32Array(n * VPC * 2);
  const sI = new Uint16Array(n * VPC * 4), sW = new Float32Array(n * VPC * 4), ind = [];
  const morphs = G.morphAttributes.position || [], mOut = morphs.map(() => new Float32Array(n * VPC * 3));
  const p = new THREE.Vector3(), nr = new THREE.Vector3(), d = new THREE.Vector3(), tg = new THREE.Vector3(), q = new THREE.Vector3(), dn = new THREE.Vector3(0, -1, 0), na = new THREE.Vector3(), nb = new THREE.Vector3(), nc = new THREE.Vector3();
  for (let k = 0; k < n; k++) {
    // pick a triangle by area * coverage
    const r = rnd() * tot; let lo = 0, hi = wts.length - 1; while (lo < hi) { const m = (lo + hi) >> 1; if (wts[m] < r) lo = m + 1; else hi = m; }
    const [i0, i1, i2, cv] = T[lo];
    let u = rnd(), v = rnd(); if (u + v > 1) { u = 1 - u; v = 1 - v; } const w0 = 1 - u - v;
    a.fromBufferAttribute(P, i0); b.fromBufferAttribute(P, i1); c.fromBufferAttribute(P, i2);
    p.set(0, 0, 0).addScaledVector(a, w0).addScaledVector(b, u).addScaledVector(c, v);
    na.fromBufferAttribute(Nn, i0); nb.fromBufferAttribute(Nn, i1); nc.fromBufferAttribute(Nn, i2);
    nr.set(0, 0, 0).addScaledVector(na, w0).addScaledVector(nb, u).addScaledVector(nc, v).normalize();
    if (opts.center && nr.dot(q.subVectors(p, opts.center)) < 0) nr.negate();   // closed shells (hats): always grow outward
    if (opts.center && nr.dot(q.subVectors(p, opts.center).normalize()) < 0.2) nr.lerp(q, 0.6).normalize();
    const wild = opts.wild;
    const eg = opts.edge ? Math.max(0, 1 - cv * 1.8) : 0;   // border wisps: shorter, lying along the skin, slightly upward -> feathered edge
    d.copy(nr).multiplyScalar(opts.out * (1 - 0.5 * eg)).addScaledVector(dn, opts.down * (1 - 1.4 * eg)).add(q.set(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).multiplyScalar(wild)).normalize();
    tg.crossVectors(nr, d); if (tg.lengthSq() < 1e-6) tg.set(1, 0, 0); tg.normalize();
    tg.applyAxisAngle(d, (rnd() - 0.5) * 1.2);   // spread the card planes so they never line up
    const L = (opts.len[0] + (opts.len[1] - opts.len[0]) * rnd()) * (0.45 + 0.55 * cv) * inv;
    const W = (opts.wid[0] + (opts.wid[1] - opts.wid[0]) * rnd()) * inv;
    const src = w0 > u && w0 > v ? i0 : (u > v ? i1 : i2);
    const base = k * VPC;
    let cx = p.x - nr.x * 0.002 * inv, cy = p.y - nr.y * 0.002 * inv, cz = p.z - nr.z * 0.002 * inv;
    const dir = d.clone();
    for (let j = 0; j <= SEG; j++) {
      const f = j / SEG, half = W * 0.5 * (1 - 0.55 * f);
      for (let side = 0; side < 2; side++) {
        const o = base + j * 2 + side, sg = side ? 1 : -1;
        pos[o * 3] = cx + tg.x * half * sg; pos[o * 3 + 1] = cy + tg.y * half * sg; pos[o * 3 + 2] = cz + tg.z * half * sg;
        nor[o * 3] = nr.x * 0.7 + d.x * 0.3; nor[o * 3 + 1] = nr.y * 0.7 + d.y * 0.3; nor[o * 3 + 2] = nr.z * 0.7 + d.z * 0.3; uv[o * 2] = side; uv[o * 2 + 1] = f; sh[o * 2] = f; sh[o * 2 + 1] = cv;
        for (let m = 0; m < 4; m++) { sI[o * 4 + m] = SI.getComponent(src, m); sW[o * 4 + m] = SW.getComponent(src, m); }
        morphs.forEach((ma, mi) => { const A = mOut[mi]; for (let x = 0; x < 3; x++) A[o * 3 + x] = ma.getComponent(i0, x) * w0 + ma.getComponent(i1, x) * u + ma.getComponent(i2, x) * v; });
      }
      if (j < SEG) {
        const o = base + j * 2; ind.push(o, o + 1, o + 2, o + 1, o + 3, o + 2);
        dir.addScaledVector(dn, opts.sag).normalize();   // gravity bend along the strand
        cx += dir.x * L / SEG; cy += dir.y * L / SEG; cz += dir.z * L / SEG;
      }
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  g.setAttribute('shell', new THREE.BufferAttribute(sh, 2));
  g.setAttribute('skinIndex', new THREE.BufferAttribute(sI, 4)); g.setAttribute('skinWeight', new THREE.BufferAttribute(sW, 4));
  g.setAttribute('normal', new THREE.BufferAttribute(nor, 3)); g.setIndex(ind);
  if (morphs.length) { g.morphAttributes.position = mOut.map(A => new THREE.BufferAttribute(A, 3)); g.morphTargetsRelative = true; }
  return g;
}

export function cardMaterials(col, grey, U) {
  const mk = soft => {
    const m = new THREE.MeshStandardMaterial({ map: clumpTexture(), color: new THREE.Color(col), roughness: 0.85, metalness: 0, side: THREE.DoubleSide,
      transparent: soft, depthWrite: !soft, alphaTest: soft ? 0 : 0.5 });
    m.onBeforeCompile = sh => {
      sh.uniforms.uWind = U.wind; sh.uniforms.uTime = U.time; sh.uniforms.uBob = U.bob; sh.uniforms.uGrey = { value: grey };
      sh.vertexShader = 'attribute vec2 shell; varying vec2 vShell; uniform vec3 uWind; uniform float uTime; uniform float uBob;\n' + sh.vertexShader.replace('#include <begin_vertex>', `#include <begin_vertex>
        vShell = shell; float f2 = shell.x * shell.x;
        float gust = 0.55 + 0.45 * sin( uTime * 7.0 + position.x * 0.9 + position.y * 0.6 ) * sin( uTime * 2.7 + position.z * 0.4 );
        transformed += uWind * gust * f2 * 0.05;
        transformed.y -= uBob * f2 * 0.012;`);
      sh.fragmentShader = 'varying vec2 vShell; uniform float uGrey;\n' + sh.fragmentShader
        .replace('#include <map_fragment>', `
          vec4 st = texture2D( map, vMapUv );
          diffuseColor.a *= st.a;
          float gr = smoothstep( 0.9, 0.99, st.r ) * uGrey * 0.8;
          diffuseColor.rgb = mix( diffuseColor.rgb * ( 0.7 + st.r * 1.6 ), vec3( 0.4, 0.38, 0.36 ), gr );
          diffuseColor.rgb *= 0.5 + 0.5 * vShell.x;   // root occlusion`)
        .replace('#include <normal_fragment_begin>', THREE.ShaderChunk.normal_fragment_begin.replace('gl_FrontFacing ? 1.0 : - 1.0', '1.0'))
        .replace('#include <alphatest_fragment>', soft ? 'if ( diffuseColor.a > 0.5 || diffuseColor.a < 0.03 ) discard;' : 'if ( diffuseColor.a < 0.5 ) discard;');
    };
    m.customProgramCacheKey = () => soft ? 'furcard_s' : 'furcard_c';
    return m;
  };
  return [mk(false), mk(true)];
}
