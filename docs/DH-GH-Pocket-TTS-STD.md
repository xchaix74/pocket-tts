# DH + GH — Pocket-TTS STD — copy-ready text

## DockerHub — Description (must be <= 100 chars)
Pocket-TTS STD: offline CPU English TTS, voice cloning, port 9159

## DockerHub — Overview (copy all)
# Pocket-TTS STD

Kyutai Pocket TTS, STD variant. Offline, CPU only, port 9159.

Model: english_2026-10, WITH voice cloning.
Server: FastAPI, GET /health, GET /, POST /tts.
Audio: WAV, PCM 16-bit mono, 24000 Hz.

## Endpoints
- GET /health — {"status":"healthy"}
- GET / — owner web UI
- POST /tts — Form: text, voice_url, voice_wav, teacher_force_previous_chunk

## Voice — correct usage for this STD
- Default: send text only, no voice_url, no voice_wav.
- Voice cloning: upload voice_wav (.wav file), or voice_url with a full audio URL:
  hf://kyutai/tts-voices/alba-mackenna/casual.wav
- DO NOT use a bare name such as voice_url=alba.
  The owner rejects predefined names when weights are custom (has_custom_weights).
  That is BY-DESIGN, not a bug. Use a full audio file / URL instead.

## Verified limits
- Empty text: 400 Text cannot be empty (send text=%20%20%20, not empty text=)
- voice_url + voice_wav together: 400 Cannot provide both
- Truly empty text=: 422 from FastAPI, not from owner code
- Malay with English model: audio ok, American accent. English model, not a Malay model.
- Short text: teacher_force makes no difference (1 chunk). Use long text for a difference.

## Run (central compose)
- Service: pocket-tts-std, port 9159
- Model shared outside std/, mounted read-only
- docker logs pocket-tts-std to check

## Status
- SERVER PARTIALLY PASSED, not full PASS
- Not yet tested: GET / UI, CLI generate, CLI export_voice, --quantize, teacher_force with long text
- See docs/HANDOVER-Pocket-TTS-STD.md for the full list

## GitHub — README (copy all)
# Pocket-TTS STD

Kyutai Pocket TTS, STD variant. Offline, CPU only, port 9159.
Model english_2026-10, WITH voice cloning.

## Layout
- std/ — STD: Dockerfile, app_main.py, config-english-std.yaml, pocket_tts/
- model/ — shared model outside std/, mounted read-only
- docs/HANDOVER-Pocket-TTS-STD.md — handover note, PASS / BY-DESIGN / NOT-YET lists

## API
- GET /health
- GET /
- POST /tts — text, voice_url, voice_wav, teacher_force_previous_chunk

## Voice
- Default: text only
- Cloning: voice_wav upload, or voice_url with full audio URL hf://...
- Do not use voice_url=alba bare name — owner rejects it when weights are custom

## Test collection
- Collection outside the project: audio/en/<n>.wav + audio/transcripts/en/<n>.txt
- Use matching pairs, do not invent test text for cloning tests

## Rules
- dev.sh is generic, owned by CG. Do not rewrite without CG approval.
- Do not modify CG code. Do not overwrite owner files in std/pocket_tts/config/.
- Audio must be listened to by the user. File size / HTTP 200 alone is NOT PASS.

## GitHub — About (copy)
Description: Pocket-TTS STD: offline CPU English TTS, voice cloning, port 9159
Topics: tts, voice-cloning, fastapi, docker, cpu, kyutai, pocket-tts
Website: (leave empty — use your repo)

## CHANGELOG — entry to copy into CHANGELOG.md
## [std-0.1.0] — 08/12/2026
- STD server: GET /health, POST /tts default / hf:// / voice_wav — PASSED with listening check
- 400 empty text + 400 both voices — PASSED
- Voice cloning English PASSED, Malay sounds American (expected, English model)
- BY-DESIGN: voice_url=alba bare name rejected by owner when weights are custom
- NOT YET: GET / UI, CLI generate, CLI export_voice, --quantize, teacher_force with long text
