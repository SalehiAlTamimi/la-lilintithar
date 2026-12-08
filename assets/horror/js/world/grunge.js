// Shared "used, neglected factory" layer for every material: injected into MeshStandardMaterial via onBeforeCompile.
// Object-space triplanar noise (no UV seams, no swimming on the skinned robot), plus the baked `_dirt` vertex
// attribute from bpy (> 0 convex edges, < 0 creases) where a model has it.
//   - rust blooms in creases / near the floor, using the CC0 ambientCG rust colour map
//   - chipped paint / bare-metal edge wear on convex edges
//   - grime in creases, vertical drip streaks on walls and machine sides
//   - oil stains (dark, glossy) low down
//   - dust on up-facing surfaces (matte, light grey-brown) — so the flashlight never gets a clean sheen
import * as THREE from 'three';

const TL = new THREE.TextureLoader();
let NOISE = null, RUST = null;
function shared() {
  if (!NOISE) {
    NOISE = TL.load('tex/grunge_noise.png'); NOISE.wrapS = NOISE.wrapT = THREE.RepeatWrapping;
    RUST = TL.load('tex/rust_c.jpg'); RUST.wrapS = RUST.wrapT = THREE.RepeatWrapping; RUST.colorSpace = THREE.SRGBColorSpace;
  }
  return { NOISE, RUST };
}

export const GRUNGE_PRESETS = {
  machine: { rust: 0.55, edge: 0.75, grime: 0.8, streak: 0.6, oil: 0.55, dust: 0.75, scale: 0.55 },
  wood:    { rust: 0.0, edge: 0.55, grime: 0.9, streak: 0.2, oil: 0.25, dust: 0.85, scale: 0.7 },
  robot:   { rust: 0.45, edge: 0.6, grime: 0.9, streak: 0.5, oil: 0.5, dust: 0.25, scale: 1.6, soot: 0.6 },
  wall:    { rust: 0.25, edge: 0.0, grime: 0.6, streak: 0.85, oil: 0.15, dust: 0.35, scale: 0.18 },
  floor:   { rust: 0.1, edge: 0.0, grime: 0.6, streak: 0.0, oil: 0.6, dust: 0.55, scale: 0.12 },
  tray:    { rust: 0.0, edge: 0.4, grime: 0.9, streak: 0.0, oil: 0.4, dust: 0.6, scale: 2.2 },
};

export function grunge(mat, preset = 'machine', opts = {}) {
  if (mat.userData.grunge) return mat;
  const P = Object.assign({ rust: 0, edge: 0, grime: 0, streak: 0, oil: 0, dust: 0, scale: 0.5, soot: 0, minRough: 0.55 }, GRUNGE_PRESETS[preset] || {}, opts);
  const { NOISE, RUST } = shared();
  const hasDirt = !!opts.dirt;
  mat.userData.grunge = preset;
  const prev = mat.onBeforeCompile;
  mat.onBeforeCompile = (sh, r) => {
    if (prev) prev(sh, r);
    Object.assign(sh.uniforms, {
      gNoise: { value: NOISE }, gRust: { value: RUST },
      gAmt: { value: new THREE.Vector4(P.rust, P.edge, P.grime, P.streak) },
      gAmt2: { value: new THREE.Vector4(P.oil, P.dust, P.scale, P.soot) },
      gMinR: { value: P.minRough },
    });
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', `#include <common>
        varying vec3 vGPos; varying vec3 vGNrm; varying float vGDirt; varying float vGH;
        ${hasDirt ? 'attribute float _dirt;' : ''}`)
      .replace('#include <begin_vertex>', `#include <begin_vertex>
        vGPos = position; vGNrm = normal; vGH = position.y;
        #ifdef USE_INSTANCING
          vGPos += instanceMatrix[3].xyz * 0.37; vGH += instanceMatrix[3].y;
          vGNrm = mat3(instanceMatrix) * normal;
        #endif
        vGDirt = ${hasDirt ? '_dirt' : '0.0'};`);
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', `#include <common>
        uniform sampler2D gNoise; uniform sampler2D gRust; uniform vec4 gAmt; uniform vec4 gAmt2; uniform float gMinR;
        varying vec3 vGPos; varying vec3 vGNrm; varying float vGDirt; varying float vGH;
        vec4 gTri(sampler2D t, vec3 p, vec3 w) { return texture2D(t, p.yz) * w.x + texture2D(t, p.xz) * w.y + texture2D(t, p.xy) * w.z; }`)
      .replace('#include <metalnessmap_fragment>', `#include <metalnessmap_fragment>
      {
        roughnessFactor = max(roughnessFactor, gMinR);
        vec3 N = normalize(vGNrm);
        vec3 w = pow(abs(N), vec3(4.0)); w /= (w.x + w.y + w.z);
        vec3 p = vGPos * gAmt2.z;
        vec4 nA = gTri(gNoise, p, w);
        vec4 nB = gTri(gNoise, p * 4.3 + 0.37, w);
        float up = smoothstep(0.55, 0.92, N.y);
        float side = 1.0 - abs(N.y);
        float low = 1.0 - smoothstep(0.0, 1.4, vGH);
        float edge = smoothstep(0.12, 0.55, vGDirt);
        float cav = smoothstep(0.08, 0.5, -vGDirt);
        // crease grime + darker near the floor
        diffuseColor.rgb *= 1.0 - cav * 0.6 * gAmt.z;
        diffuseColor.rgb *= 1.0 - low * 0.28 * gAmt.z;
        // soot / scorching (robot): large dark patches
        float soot = smoothstep(0.45, 0.8, nA.r) * gAmt2.w;
        diffuseColor.rgb *= 1.0 - soot * 0.65; roughnessFactor = mix(roughnessFactor, 0.95, soot * 0.6);
        // drip streaks down vertical faces
        float hz = dot(vGPos.xz, vec2(0.71, 0.71)) * gAmt2.z * 3.0;
        float st = smoothstep(0.55, 0.85, texture2D(gNoise, vec2(hz, vGPos.y * gAmt2.z * 0.12)).b) * side * gAmt.w;
        diffuseColor.rgb *= 1.0 - st * 0.38; roughnessFactor = mix(roughnessFactor, 0.9, st * 0.5);
        // rust blooms
        float rm = smoothstep(0.6, 0.8, nA.r * 0.7 + nB.g * 0.3 + cav * 0.35 + low * 0.2) * gAmt.x;
        vec3 rc = gTri(gRust, vGPos * 0.9, w).rgb * vec3(0.42, 0.32, 0.26);
        diffuseColor.rgb = mix(diffuseColor.rgb, rc, rm);
        roughnessFactor = mix(roughnessFactor, 0.97, rm); metalnessFactor = mix(metalnessFactor, 0.15, rm);
        // chipped paint / bare steel on convex edges
        float ew = edge * smoothstep(0.32, 0.62, nB.g) * gAmt.y;
        diffuseColor.rgb = mix(diffuseColor.rgb, vec3(0.11, 0.115, 0.12), ew);
        roughnessFactor = mix(roughnessFactor, 0.42, ew); metalnessFactor = mix(metalnessFactor, 0.9, ew);
        // oil stains: dark and slick, low down
        float oil = smoothstep(0.7, 0.86, nB.r) * (0.35 + low) * gAmt2.x;
        oil = clamp(oil, 0.0, 1.0);
        diffuseColor.rgb *= 1.0 - oil * 0.6; roughnessFactor = mix(roughnessFactor, 0.32, oil);
        // dust on horizontals
        float du = up * smoothstep(0.2, 0.7, nB.g * 0.55 + nA.r * 0.45) * gAmt2.y;
        vec3 dustC = clamp(diffuseColor.rgb * 1.7 + vec3(0.012), vec3(0.0), vec3(0.075, 0.072, 0.066));
        diffuseColor.rgb = mix(diffuseColor.rgb, dustC, du * 0.8);
        roughnessFactor = mix(roughnessFactor, 1.0, du); metalnessFactor = mix(metalnessFactor, 0.0, du);
        // oil can go glossy below the floor clamp, everything else stays matte under the beam
        // fine speckle so no surface is a flat colour
        diffuseColor.rgb *= 0.9 + 0.2 * nB.b;
      }`);
  };
  const key0 = mat.customProgramCacheKey ? mat.customProgramCacheKey.bind(mat) : () => '';
  mat.customProgramCacheKey = () => key0() + '|grunge:' + preset + (hasDirt ? 'D' : '') + JSON.stringify(P);
  mat.needsUpdate = true;
  return mat;
}
