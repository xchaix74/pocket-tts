# HANDOVER — Pocket-TTS STD

## Status
- STD: SERVER LULUS SEBAHAGIAN — bukan PASS penuh
- Tarikh ujian terakhir: 08/12/2026
- Port: 9159
- Model: english_2026-10, WITH voice cloning, CPU only
- Model shared di luar std/, mount read-only
- Image: pocket-tts-std
- Container: pocket-tts-std — Up, Uvicorn 0.0.0.0:9159

## Struktur (jangan salah path lagi)
- pocket-tts/ — root projek
    - std/ — STD: Dockerfile, app_main.py, config-english-std.yaml, pocket_tts/, scripts/dev.sh
    - model/ — shared model, model/english/ — BUKAN dalam std/
    - docs/ — nota ini
- Kod owner: std/pocket_tts/main.py, std/pocket_tts/models/tts_model.py, std/pocket_tts/utils/utils.py
- Koleksi ujian suara + teks BUKAN dalam pocket-tts/ — di audio/ :
    - audio/en/<n>.wav + audio/transcripts/en/<n>.txt — pasangan sepadan
    - audio/ms/<n>.wav + audio/transcripts/ms/<n>.txt — Melayu
    - Jangan guna fail besar 100MB+ untuk ujian TTS — owner potong 30 saat juga

## Apa yang LULUS (awak dengar sendiri)
- GET /health — {"status":"healthy"}
- POST /tts default voice (tiada voice_url, tiada voice_wav) — 200
    - Teks: transcripts/en/2.txt — clear, tapi laju, jeda noktah pendek
- POST /tts voice_url=hf://kyutai/tts-voices/alba-mackenna/casual.wav — 200, 124844 byte
    - Dengar: clear, male, English
- POST /tts voice_wav=@audio/en/1.wav + text transcripts/en/1.txt — 200, 662444 byte
    - Voice cloning LULUS untuk English
- POST /tts voice_wav=@audio/ms/1.wav + teks Melayu — 200, 320684 byte
    - Dengar: sound ok, tapi slang American cakap Melayu — JANGKAAN, model English
- POST /tts text=%20%20%20 — 400 Text cannot be empty — LULUS
- POST /tts voice_url + voice_wav serentak — 400 Cannot provide both — LULUS
- POST /tts teacher_force_previous_chunk=true + teks pendek 2.txt — 200, saiz sama 485804 byte
    - JANGKAAN: teks pendek muat 1 chunk, tiada beza. Kena teks panjang untuk beza.

## Apa yang BY-DESIGN / BUKAN BUG — jangan "betulkan"
- POST /tts voice_url=alba (nama sahaja) — 500
    - Sebab: std/pocket_tts/models/tts_model.py:1101-1107
    - if has_custom_weights: raise ValueError — predefined state dikira dengan weights release asal
    - STD guna weights tempatan model/english/model.safetensors, jadi has_custom_weights=True
    - Owner suruh: Pass the voice as an audio file instead
    - Cara betul STD: guna URL audio penuh hf://.../alba-mackenna/casual.wav, atau upload voice_wav
    - JANGAN pindah config masuk std/pocket_tts/config/ dan JANGAN tindih english_2026-10.yaml / english.yaml owner
- POST /tts text= kosong tulen — 422 dari FastAPI, bukan 400 owner
    - FastAPI anggap medan tiada bila nilai kosong. Kod owner tidak sempat jalan.
    - Ujian 400 yang sah: text=%20%20%20 (ruang yang di-encode)
- Amaran HF Hub unauthenticated — amaran saja, bukan error. Tanpa HF_TOKEN pun download jalan.

## Apa yang BELUM UJI — jangan claim PASS penuh
- GET / — UI HTML, ganti DEFAULT_TEXT_PROMPT
- POST /tts voice_url format salah (bukan http/https/hf/nama) — patut 400
- POST /tts teacher_force dengan teks PANJANG (gabung 1.txt+2.txt+3.txt)
- CLI generate dalam image STD — semua option owner
- CLI export_voice dalam image STD
- serve --default-voice / --quantize ikut STD atau tidak
- Housekeeping / diary / DH / GH — fail di bawah ini untuk mula

## Fail STD
- std/app_main.py — thin wrapper sahaja, exec pocket_tts serve --host 0.0.0.0 --port 9159 --config
- std/config-english-std.yaml — paths relatif model/english/model.safetensors, model/english/tokenizer.json
- std/Dockerfile — CG-standard, 2-step pip, /tmp/cg-wheels
- std/requirements.txt — 16 pin exact dari owner uv.lock
- dev.sh — GENERIC, milik CG. JANGAN rewrite tanpa kelulusan CG.
- CG code — JANGAN ubah. Apa-apa lock/materialize tanya team CG.

## Perintah ujian yang sah (dari folder audio/)
- Default: curl -X POST http://127.0.0.1:9159/tts -F "text=$(cat transcripts/en/2.txt)" -o /tmp/pocket-tts-default-2.wav
- Cloning: curl -X POST http://127.0.0.1:9159/tts -F "text=$(cat transcripts/en/1.txt)" -F "voice_wav=@en/1.wav" -o /tmp/pocket-tts-en1.wav
- Log: docker logs pocket-tts-std — 500 lama 1x, 422 3x, 400 2x, lepas tu semua 200. Tiada error baru.

## Kerja team AI seterusnya
1. Uji GET / , voice_url salah, teacher_force teks panjang
2. Uji CLI generate + export_voice dalam container STD
3. Baru tulis README / CHANGELOG muktamad dan upload DH / GH
4. Jangan padam fail owner dalam std/pocket_tts/config/
5. Setiap ujian audio: user mesti dengar sendiri. Output / saiz fail sahaja BUKAN PASS.
