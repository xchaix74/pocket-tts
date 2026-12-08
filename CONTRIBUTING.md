cat > README.md << 'EOF'
# Pocket-TTS STD

CPU-only Pocket-TTS STD 4.0.1, config `english_2026-10`, with voice cloning.

## Run

    docker pull xchaix74/pocket-tts:std
    docker run --rm -p 9159:9159 xchaix74/pocket-tts:std

Health check: `GET /health` returns `{"status":"healthy"}`.

## Notes

- English only.
- CPU only, no CUDA.
- Model is shared and mounted read-only. It is not copied into the image.
- Serve port: `9159`.
- Traefik path: `/tts/pocket-tts-std`.
- Docker Hub: https://hub.docker.com/r/xchaix74/pocket-tts
- Docs: `docs/HANDOVER-Pocket-TTS-STD.md`, `docs/DH-GH-Pocket-TTS-STD.md`
EOF
cat README.md
