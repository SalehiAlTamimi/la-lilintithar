# Voice & crowd audio credits — ليالي الرصاص | نوتشى سفينتسا

All licences checked on 2026-12-07 (UTC+3) on the source pages.

## Text-to-speech voices (Piper, run offline on the box)
| Model | Dataset licence | Notes |
|---|---|---|
| `ru_RU-denis-medium` — https://huggingface.co/rhasspy/piper-voices/tree/main/ru/ru_RU/denis/medium | **CC0** (dataset: https://github.com/OHF-Voice/voice-datasets) | Fine-tuned from the `rdh` nl_BE base model (CC0). |
| `ru_RU-dmitri-medium` — https://huggingface.co/rhasspy/piper-voices/tree/main/ru/ru_RU/dmitri/medium | **CC0** (same dataset repo) | Model card says it was fine-tuned from the US-English `hifi_tts_92` base model. Hi-Fi TTS is published under CC BY 4.0, so as a courtesy credit: "Hi-Fi TTS dataset (Bakhturina et al., NVIDIA), CC BY 4.0" — the Russian voice itself is CC0. |

The Piper engine (GPL) is used only as a tool on the box; it is **not** shipped in the app. Only the rendered `.m4a` files ship.
Not used: `ru_RU-ruslan` (CC BY-NC-SA), `ru_RU-irina` (unclear), edge-tts / Microsoft voices (user decision: Piper only), `ar_JO-kareem` (not needed; Rakan is text-only).

## Recorded crowd sounds (all CC0 1.0, freesound.org, by Craig Smith "craigsmith")
Used via freesound's public HQ preview of each sound; licence link on every page = https://creativecommons.org/publicdomain/zero/1.0/
| ID | Title | URL | Used in |
|---|---|---|---|
| 438412 | G29-52-Men Laugh Indoors | https://freesound.org/people/craigsmith/sounds/438412/ | laugh_j1–j5 (main layer) |
| 480806 | R15-82-Men Laughing Heartily | https://freesound.org/people/craigsmith/sounds/480806/ | laugh_j1, j4, j5 |
| 480768 | R15-84-Intimate Group Laughing | https://freesound.org/people/craigsmith/sounds/480768/ | laugh_j2, j3, j5 |
| 481735 | R15-32-Man Laughing Heartily | https://freesound.org/people/craigsmith/sounds/481735/ | laugh_j2, j4 |
| 480727 | R08-41-Small Gathering of Friends | https://freesound.org/people/craigsmith/sounds/480727/ | babble bed |
| 482798 | R27-22-Medium Group Talk and Cheer | https://freesound.org/people/craigsmith/sounds/482798/ | babble bed (quiet, low-passed) |

Downloaded but unused (also CC0): 486183 (mixed men/women laughter). Nothing from the user's Jolly 2 files or any game was used.

## Processing
All character voices, megaphone, phone and distance effects, laugh mixes and the babble bed were made on the box with ffmpeg + numpy (`src/build.py`). No AI voice cloning of real people.
