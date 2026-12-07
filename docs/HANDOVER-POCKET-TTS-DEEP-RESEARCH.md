# Pocket-TTS — Deep Research / Handover

Tarikh semak: 2026-12-07
Sumber utama: GitHub kyutai-labs/pocket-tts, Hugging Face kyutai/pocket-tts, PyPI pocket-tts, Docker Hub pihak ketiga.

## 1. Jawapan pendek — nama betul atau salah?

Nama **betul**.

- Nama rasmi: **Pocket TTS**
- Repo GitHub: `kyutai-labs/pocket-tts`
- Pakej PyPI: `pocket-tts`
- Modul Python: `pocket_tts`
- Repo berat HF: `kyutai/pocket-tts`
- Pembangun: **Kyutai Labs**
- Tagline rasmi: "A TTS that fits in your CPU (and pocket)"

Jangan tukar kepada nama lain. Yang selalu keliru ialah:
- `PocketTTS.cpp` = port C++ komuniti, bukan upstream
- `pocket-tts-wyoming` = wrapper Wyoming / Home Assistant
- `pocket-tts-mlx`, `pocket-tts-candle`, `pocket-tts-xn` = port alternatif
- `pocket-studio-pocket-tts` = imej Docker pihak ketiga, bukan imej rasmi Kyutai

## 2. Apa itu Pocket-TTS?

TTS kecil untuk CPU, bukan GPU-first.

- Model utama: lebih kurang 100M parameter
- Bahasa: English, French, German, Portuguese, Italian, Spanish, Dutch
- Audio: 24 kHz mono, streaming
- Latensi: lebih kurang 200 ms ke chunk pertama
- Kelajuan: lebih kurang 6x real-time pada CPU MacBook Air M4
- Ciri: voice cloning, Python API, CLI, serve HTTP
- Python: 3.10 hingga 3.14
- PyTorch: 2.5+

## 3. Versi semasa

- PyPI yang ditemui: **4.0.1**
- Perubahan 4.0.1: baiki model sub-20M, `english_2026-10` jadi model English lalai, baca config/web sebagai UTF-8, baiki training loader.
- GitHub semasa semakan: 236 commit, 10,522 stars, 1,128 fork, 16 release/tag, lesen MIT, tidak archived.
- Model kecil English baharu: 18.2M, 6.9M, 1.9M parameter, termasuk varian `_refl`.

Amaran versi: jangan anggap folder tempatan sama dengan `main` terkini tanpa semak `git log` / `git remote -v`. Folder tempatan bertarikh 19 Nov 2026, jadi ia mungkin snapshot lama.

## 4. GitHub — sumber sah

URL: https://github.com/kyutai-labs/pocket-tts

Struktur utama yang sama dengan folder tempatan:
- `pocket_tts/`
- `rust/`
- `training/`
- `tests/`
- `docs/`
- `Dockerfile`
- `docker-compose.yaml`
- `docker-bake.hcl`
- `swarm-config.yaml`
- `deploy.sh`
- `pyproject.toml`
- `uv.lock`

Jadi folder tempatan memang clone upstream, bukan projek lain.

## 5. Hugging Face — dua repo berat, jangan campur

### 5.1 `kyutai/pocket-tts` — DENGAN voice cloning

- Gated: perlu terima terma prohibited-use di HF + login `hf auth login`
- Berat mengandungi encoder voice-cloning
- Lesen berat: CC-BY-4.0
- Polisi: dilarang clone suara tanpa izin eksplisit dan sah, dilarang impersonation / penipuan / misinformation

### 5.2 `kyutai/pocket-tts-without-voice-cloning` — TANPA voice cloning

- Tidak gated
- Encoder `mimi.encoder*` di-zero-kan
- Sesuai untuk build awam / tanpa token / tanpa cloning
- Lesen: CC-BY-4.0

### 5.3 Bukti fail tempatan = varian cloning

Fail tempatan:
- `weights/english/model.safetensors`
- Saiz: **219,029,196 bytes**

Saiz itu sama tepat dengan mirror cloning yang didokumenkan:
- Mirror: `latent-variable/pocket-tts-cloning-en`
- Fail: `languages/english/model.safetensors`
- Saiz: `219029196`
- SHA256 didakwa: `473f47d99560bd50eb8b4509d3cacfe7f316ab20bdca86505403a2e6a936a6e9`

Kesimpulan: fail tempatan hampir pasti berat **dengan voice cloning**, bukan varian tanpa cloning.

Wajib sahkan dengan:
```bash
sha256sum weights/english/model.safetensors
```

Jika hash sama dengan di atas, sah cloning. Jika berbeza, ia mungkin revision lain, bukan semestinya rosak.

### 5.4 `weights/english-local.yaml`

Ini bukan fail upstream standard. Ia nampak seperti config tempatan yang diubah untuk tunjuk ke fail berat tempatan. Perlu buka dan bandingkan dengan `pocket_tts/config/english*.yaml` sebelum rebuild.

## 6. Docker Hub — TIADA imej rasmi Kyutai ditemui

Hasil carian: **tiada repo Docker Hub rasmi `kyutai/pocket-tts`**.

Yang ditemui ialah pihak ketiga, contoh:
- `alfchee/pocket-studio-pocket-tts:main`
- `docker run -p 8000:8000 alfchee/pocket-studio-pocket-tts:main`

Jangan anggap imej pihak ketiga itu rasmi. Untuk rebuild moden, guna Dockerfile upstream sendiri, bukan pull imej orang lain.

## 7. Kaedah rebuild moden tanpa venv

Ini paling penting: **upstream sendiri sudah tidak guna venv klasik**.

Kaedah rasmi upstream:

### 7.1 `uvx` — tanpa install kekal

```bash
uvx pocket-tts generate
uvx pocket-tts serve
```

Untuk CPU-only di Linux:

```bash
uvx --index https://download.pytorch.org/whl/cpu pocket-tts generate
```

### 7.2 `uv` — projek

```bash
uv add pocket-tts
uv run pocket-tts generate
uv run pocket-tts serve
```

### 7.3 `pip` — masih boleh, tapi elak CUDA besar di Linux

```bash
pip install pocket-tts --extra-index-url https://download.pytorch.org/whl/cpu
```

Sebab: `pip install pocket-tts` biasa di Linux boleh tarik build CUDA PyTorch, lebih kurang 3 GB berbanding 200 MB CPU-only.

### 7.4 Docker — kaedah paling sesuai untuk node1

Dockerfile upstream:
- Base: `ghcr.io/astral-sh/uv:debian`
- Copy: `pyproject.toml`, `uv.lock`, `README.md`, `.python-version`, `pocket_tts`
- Smoke test: `uv run pocket-tts --help`
- Entrypoint: `uv run pocket-tts`

Compose upstream:
- Port: `8000`
- Command: `serve --host 0.0.0.0`
- Volume: `/root/.cache/pocket_tts`, `/root/.cache/huggingface`
- Restart: `unless-stopped`

Jadi rebuild moden = **Docker + uv**, bukan `python -m venv`.

### 7.5 Binary Rust — tanpa Python langsung

Setiap release GitHub ada binary `pocket-tts` untuk Linux/macOS/Windows.

```bash
tar xzf pocket-tts-*-x86_64-unknown-linux-gnu.tar.gz
./pocket-tts-*/pocket-tts generate --text "Hello world." --voice marius
```

Had:
- CPU sahaja
- Tidak boleh load training checkpoint `--checkpoint`
- Audio tidak bit-identical dengan Python sebab sampling noise berbeza
- x86 biasa perlu AVX2; CPU lama guna arkib `-v2` SSE4.2

## 8. Apa yang sudah ada dalam folder tempatan

Bukti folder tempatan sudah pernah dibuat / dicuba:

- Clone upstream lengkap: `pocket_tts`, `rust`, `training`, `tests`, `docs`
- Folder kosong / placeholder: `fat`, `fat-live`, `slim`, `slim+`
- Folder STD: `std/`
- Fail ujian tempatan:
  - `std/kpm-pocket-en.wav`
  - `std/kpm-pocket-en.opus`
  - `std/kpm-pocket.wav`
  - `std/kpm-pocket.opus`
  - `std/pocket-verdict-bm.wav`
  - `std/pocket-verdict-en.wav`
  - `std/NOTA-STD19-Pocket-TTS.md`
- Berat tempatan: `weights/english/model.safetensors`, `tokenizer.json`
- Config tempatan: `weights/english-local.yaml`

Tafsiran: STD19 sudah pernah jalan dan hasilkan audio. Folder `fat`, `fat-live`, `slim`, `slim+` kosong bermaksud varian itu belum dibuat / belum diisi, atau sudah dibersihkan.

## 9. Isu Bahasa Melayu / Bahasa Indonesia

**Tiada model rasmi Malay / Bahasa Melayu dari Kyutai.**

Yang ada dalam senarai komuniti:
- **Pocket TTS Indonesian** oleh `@anak10thn`, 6 layers
- Config: `hf://anak10thn/pocket-tts-indonesian/indonesian_6l.yaml@6196fe14c6c2108332c16d33c864c8901c044aaa`

Itu **Indonesian**, bukan Malay Malaysia. Jangan label sebagai model BM rasmi. Ia boleh jadi titik mula paling dekat, tetapi sebutan, kosa kata, dan prosodi tidak sama dengan BM baku Malaysia.

Untuk BM, pilihan yang jujur:
1. Cuba model Indonesian komuniti sebagai ujian sahaja, bukan produk BM
2. Cuba model English untuk teks BM — bunyi biasanya pelat / tidak natural
3. Latih / fine-tune model Pocket-TTS sendiri untuk BM — ini kerja besar, perlukan data + training code upstream
4. Guna enjin TTS lain yang memang ada suara BM

Jangan dakwa `pocket-verdict-bm.wav` bermaksud model BM wujud. Fail itu hanya bukti audio BM pernah dijana, mungkin melalui voice cloning / teks BM pada model English / Indonesian.

## 10. Lesen dan peraturan

- Kod GitHub: **MIT**
- Berat HF: **CC-BY-4.0**
- Suara katalog: setiap suara ada lesen sendiri, perlu semak satu-satu
- Prohibited use: dilarang clone suara tanpa izin, impersonation, penipuan, misinformation, konten haram / privasi-invasif

Untuk build STD / FAT / SLIM:
- Simpan attribution Kyutai
- Jangan edar suara orang sebenar tanpa izin
- Jika guna berat cloning, dokumenkan ia gated dan perlukan token / persetujuan

## 11. Cadangan rebuild untuk node1

### Langkah 0 — Sahkan snapshot

```bash
cd /opt/03-ai-heavy/pocket-tts
git remote -v
git log --oneline -5
git status
cat weights/english-local.yaml
sha256sum weights/english/model.safetensors
```

### Langkah 1 — Pilih satu kaedah sahaja dulu

Cadangan: **Docker + upstream Dockerfile**, sebab:
- Tiada venv
- Reproducible
- Selari dengan cara upstream
- Mudah untuk STD

### Langkah 2 — Jangan campur dua sumber berat

Pilih satu:
- **A:** Berat tempatan cloning + config tempatan — untuk STD cloning
- **B:** HF `kyutai/pocket-tts-without-voice-cloning` — untuk build awam tanpa token

Jangan guna berat cloning tetapi dakwa ia tanpa cloning.

### Langkah 3 — Ujian minimum

```bash
docker compose up --build
pocket-tts generate --text "Hello world." --voice marius
pocket-tts serve
```

Kemudian baru buat varian STD / FAT / SLIM.

## 12. Soalan yang masih perlu dijawab sebelum rebuild penuh

1. Versi upstream mana yang mahu dibekukan? `main` terkini atau 4.0.1?
2. Mahu varian cloning atau tanpa cloning untuk STD?
3. Mahu English sahaja atau tambah Indonesian komuniti sebagai ujian?
4. `weights/english-local.yaml` itu config untuk revision berat yang mana?
5. Port dan nama container untuk STD mahu kekal 8000 atau ikut konvensyen projek lain?
6. Mahu OpenAI-compatible API atau hanya CLI + `serve` asal Kyutai?

## 13. Sumber

- GitHub: https://github.com/kyutai-labs/pocket-tts
- HF cloning: https://huggingface.co/kyutai/pocket-tts
- HF tanpa cloning: https://huggingface.co/kyutai/pocket-tts-without-voice-cloning
- PyPI: https://pypi.org/project/pocket-tts/
- DH pihak ketiga: https://hub.docker.com/r/alfchee/pocket-studio-pocket-tts
- Mirror cloning: https://huggingface.co/latent-variable/pocket-tts-cloning-en
