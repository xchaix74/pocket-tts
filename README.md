# Pocket-TTS STD

Kyutai Pocket TTS, STD variant. Offline, CPU only, port 9159.
Model english_2026-10, WITH voice cloning.

## Layout

- std/ — STD: Dockerfile, app_main.py, config-english-std.yaml, pocket_tts/
- model/ — shared model outside std/, mounted read-only
- docs/HANDOVER-Pocket-TTS-STD.md — handover note, PASS / BY-DESIGN / NOT-YET lists
- docs/DH-GH-Pocket-TTS-STD.md — copy-ready text for DockerHub + GitHub

## API

- GET /health — {"status":"healthy"}
- GET / — owner web UI
- POST /tts — Form: text, voice_url, voice_wav, teacher_force_previous_chunk
- Audio: WAV, PCM 16-bit mono, 24000 Hz

## Voice — correct usage for this STD

- Default: send text only, no voice_url, no voice_wav.
- Cloning: upload voice_wav (.wav file), or voice_url with a full audio URL:
  hf://kyutai/tts-voices/alba-mackenna/casual.wav
- DO NOT use a bare name such as voice_url=alba.
  The owner rejects predefined names when weights are custom (has_custom_weights).
  That is BY-DESIGN, not a bug.

## Status — 08/12/2026

SERVER PARTIALLY PASSED, not full PASS.

Passed with listening check:
- GET /health
- POST /tts default, hf://, voice_wav
- 400 empty text, 400 both voices
- Voice cloning English PASSED
- Malay with English model: audio ok, American accent (expected)

Not yet tested:
- GET / UI, CLI generate, CLI export_voice, --quantize, teacher_force with long text

## Test collection

Collection outside the project: audio/en/<n>.wav + audio/transcripts/en/<n>.txt
Use matching pairs, do not invent test text for cloning tests.

## Rules

- dev.sh is generic, owned by CG. Do not rewrite without CG approval.
- Do not modify CG code. Do not overwrite owner files in std/pocket_tts/config/.
- Audio must be listened to by the user. File size / HTTP 200 alone is NOT PASS.
