# Credits and licences — ليالي الرصاص | نوتشى سفينتسا

Everything shipped in this folder is original, CC0, MIT or OFL (no CC-BY assets are shipped; the one CC BY 4.0 item is the training dataset behind a CC0 Piper voice and is credited as a courtesy below; sources are listed anyway). Nothing here is non-commercial or has an unclear licence. No assets come from Jolly 2 or any other game.

| Asset | Files | Source | Licence |
|---|---|---|---|
| three.js r187 | `js/vendor/three.module.js`, `three.core.js`, `BufferGeometryUtils.js`, `GLTFLoader.js`, `SkeletonUtils.js` | https://threejs.org (npm `three@0.187.0`) | MIT (`js/vendor/THREE_LICENSE.txt`) |
| Concrete wall | `tex/wall_*.jpg` (also used for ceilings) | ambientCG **Concrete034** | CC0 1.0 |
| Concrete floor | `tex/floor_*.jpg` | ambientCG **Concrete031** | CC0 1.0 |
| Metal plates (security-room floor, stairs, shared PBR for machines) | `tex/plate_*.jpg` | ambientCG **MetalPlates006** | CC0 1.0 |
| Rust (pipes, rusted machine parts, cable 'muscles') | `tex/rust_*.jpg` | ambientCG **Rust004** | CC0 1.0 |
| Corrugated steel (main hall walls, exit door) | `tex/corr_*.jpg` | ambientCG **CorrugatedSteel005** | CC0 1.0 |
| Canteen floor tiles | `tex/tile_*.jpg` | ambientCG **Tiles074** | CC0 1.0 |
| Brushed / scratched gunmetal (robot armour, flashlight body, dark machine parts) | `tex/gun_*.jpg` | ambientCG **Metal056B** — https://ambientcg.com/view?id=Metal056B | CC0 1.0 |
| Worn steel (machine steel, trays, robot pistons, flashlight scratches) | `tex/steel_*.jpg` | ambientCG **Metal038** — https://ambientcg.com/view?id=Metal038 | CC0 1.0 |
| Chipped painted metal (machine paint, re-tinted dull Soviet green / yellow / red) | `tex/paint_*.jpg` | ambientCG **PaintedMetal006** — https://ambientcg.com/view?id=PaintedMetal006 | CC0 1.0 |
| Old planks (mess tables, benches, crates; darkened) | `tex/planks_*.jpg` | ambientCG **Planks023A** — https://ambientcg.com/view?id=Planks023A | CC0 1.0 |
| Work-suit fabric (sleeve of the first-person arm) | `tex/fabric_*.jpg` | ambientCG **Fabric030** — https://ambientcg.com/view?id=Fabric030 | CC0 1.0 |
| First-person forearm + hand mesh and its skin textures | `models/hand.glb` (arm part), `tex/skin_*.jpg` | Quaternius **Universal Base Characters** (Standard, CC0) by @Quaternius — https://quaternius.com/packs/universalbasecharacters.html (copy used: GitHub mirror NafisRayan/Animate-Rigged-Humanoid-No-Blender, licence file `License_Standard.txt` = CC0). Forearm/hand cut out in bpy, fingers re-posed around the flashlight; skin map re-graded paler | CC0 1.0 |
| Flashlight (knurled body, bezel, lens), work-suit sleeve and cuff | `models/hand.glb` | Original (modelled in bpy) | Ours |
| Post-processing + volumetric fog/light shafts, flashlight light cookie, lens-dirt overlay, fluorescent tubes, rotating beacons (all generated in code) | `js/fx/post.js`, `js/world/lights.js` | Original | Ours |
| Grunge noise (rust/oil/dust/edge-wear layer), eroded Russian enamel signs (canvas-drawn at runtime) | `tex/grunge_noise.png`, `js/world/grunge.js`, `js/world/detail.js` | Original (generated) | Ours |
| Dirty stained wood (tables, benches), dust/soot grime maps | `tex/wood_*.jpg`, `tex/grime_ao.jpg`, `tex/grime_r.jpg` | Original (generated) | Ours |
| Arabic UI font | `fonts/NotoKufiArabic.ttf` | Noto Kufi Arabic (Google Fonts) | SIL OFL 1.1 (`fonts/OFL.txt`) |
| Factory layout, kit shell, CCTV, fan, signs, hazard stripes, AI, lighting | code in `js/` | Original | Ours |
| Robot v4 (gaunt skeletal machine: skin-modifier skeleton + subdivision, enamel faceplate, red slit, cable tendons, rams) + idle/walk/run/roar clips; baked normal + AO maps `tex/robot_n.jpg`, `tex/robot_ao.jpg` | `models/robot.glb` (built in `tools/bpy/build_robot_v4.py`) | Original design and model (no franchise reference) | Ours |
| Detailed machines and props | `models/*.glb` (built in headless Blender / bpy) | Original procedural models | Ours |
| Story humans (5 workers + Shamil): base meshes, skin/eye/teeth/tongue/eyebrow/eyelash textures and meshes, work suit, shoes | `models/humans/*.gltf/.bin/.jpg/.png` | MakeHuman **system assets (CC0)** — https://github.com/makehumancommunity/makehuman-assets (`mh_sys_cc0`), assembled with **MPFB 2.0.18** (Blender add-on, used as a box-only tool; its bundled assets are CC0) — https://static.makehumancommunity.org/mpfb.html | CC0 1.0 |
| Face shape keys (visemes A–H/X, blink, brows, smile …) | morph targets in `models/humans/*.gltf` | MakeHuman/MPFB **visemes01** + **faceunits01** target packs (CC0) — https://www.makehumancommunity.org/ | CC0 1.0 |
| Body animation clips (sit idle/talk/nod, stand up, sit down, walk, jog, look around, drink, interact, torch/pistol idle, celebrate, surprise, yes/no, knockback …) retargeted to the MakeHuman rig | `models/anims_human.glb` | Quaternius **Universal Animation Library** 1 + 2 (CC0) by @Quaternius — https://quaternius.com/packs/universalanimationlibrary.html (licence files `universal-animation-library*.License.txt` = CC0) | CC0 1.0 |
| Jackets, ushanka / beanie / kepka, beards, moustaches, ushanka fur, procedural strand cards, stubble, skin wrap shading, eye wet pass; shotgun, torch, utility closet «ПОДСОБКА», gun rack, story camera work | `models/humans/*` (garments built in `tools/humans/garments.py`), `js/actors/human.js`, `js/actors/furCards.js`, `js/story/*` | Original | Ours |
| meshoptimizer decoder (for the gltfpack-compressed humans) | `js/vendor/meshopt_decoder.module.js` | meshoptimizer by Arseny Kapoulkine — https://github.com/zeux/meshoptimizer (copy from npm `three@0.187.0` examples) | MIT |
| Voices (Piper TTS, offline; CC0 Russian voices) and CC0 freesound crowd/laugh recordings, lip-sync data | `voice/*.m4a`, `voice/script.json`, `voice/lipsync.json` | See `voice/CREDITS.md` (Piper `ru_RU-denis`/`ru_RU-dmitri` CC0; courtesy credit: Hi-Fi TTS dataset, Bakhturina et al., NVIDIA, CC BY 4.0, base of dmitri; freesound sounds by craigsmith, CC0). Lip-sync cues generated with **Rhubarb Lip Sync 1.14** (MIT, box-only tool, not shipped) | CC0 1.0 (+ courtesy credit) |
| All sounds (room tone, hum, alarm, steam, burst, fan, steps, ratchet, clunk, CCTV blip, robot footsteps/run, 2 AM roar, alarm-break, jumpscare scream and thump) | synthesised at runtime in `js/core/audio.js` | Original (procedural) | Ours |
| Flight piano «Последний рассвет / آخر فجر» (sad, slow A-minor piece played from the 5:21 door to the ending) | `voice/mus_flight_piano.m4a` | **Original composition**, written and synthesised on the box with an additive physical-style piano model (inharmonic partials, 3-string detune, felt hammer, room reverb) — source `tools/music/piano.py`; no samples, no third-party music | Ours |
| M4 night systems: GPU fire/smoke/embers, heat zones, sprint + stamina, pistol (model, muzzle flash, sparks), robot immunity, phone with the commander's call screen, roll-up exit door, outside backdrop | `js/night/fire.js`, `js/night/m4.js` | Original (procedural, code-drawn) | Ours |
| Ending: snowy pine forest, falling snow, Shamil's car (generic boxy 4×4, no real make), headlights and beams | `js/night/ending.js` | Original (procedural, code-built) | Ours |
| M4 sounds (fire crackle, explosion, structural collapse, pistol, dry click, ricochet, power-down, wind, car engine, car door) | synthesised at runtime in `js/core/audio.js` | Original (procedural) | Ours |

Kenney Factory Kit / City Kit Industrial (CC0) were downloaded into `../srcassets/cc0/` for reference only and are **not** shipped in this folder (the stylised pack didn't fit the look). Robot animations were hand-keyed in bpy rather than retargeted from a third-party pack.

ambientCG textures were downloaded at 1K, re-encoded to 256–512 px JPG (ORM packing: G = roughness, B = metalness), then dirtied (darkened, stained, roughness lifted) so surfaces stay matte under the flashlight. ambientCG licence: https://docs.ambientcg.com/license/ (CC0, commercial use allowed, attribution not required).

Tools used only on the box (not shipped): Blender/bpy 5.3 (GPL), MPFB 2 (GPL code), gltfpack (MIT), Rhubarb Lip Sync (MIT), Piper (GPL), ffmpeg.
