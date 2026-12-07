# Changelog — Pocket-TTS STD

## [std-0.1.0] — 08/12/2026

### Server — passed with listening check
- GET /health — {"status":"healthy"}
- POST /tts default voice (text only) — 200
- POST /tts voice_url=hf://kyutai/tts-voices/alba-mackenna/casual.wav — 200
- POST /tts voice_wav upload — voice cloning English PASSED
- POST /tts empty text — 400 Text cannot be empty
- POST /tts voice_url + voice_wav together — 400 Cannot provide both
- POST /tts teacher_force_previous_chunk=true with short text — 200, same size (1 chunk, expected)

### Notes
- Malay text with English model: audio ok, American accent. Expected, English model.
- Truly empty text=: 422 from FastAPI, not from owner code.
- HF Hub unauthenticated warning: warning only, downloads still work.

### By-design, not a bug
- POST /tts voice_url=alba bare name — 500, rejected by owner when weights are custom.
  See std/pocket_tts/models/tts_model.py:1101-1107.
  Use a full audio file / URL instead.

### Not yet tested
- GET / UI
- CLI generate
- CLI export_voice
- serve --default-voice / --quantize
- teacher_force with long text
