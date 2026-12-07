# Pocket-TTS STD (CPU)
# STD stays CPU. Do NOT add CUDA here. FAT is separate.
# Uses owner pocket-tts 4.0.1, english_2026-10 WITH voice cloning.
# Server: owner FastAPI, GET /health, POST /tts, port 9159 in container.
# Central DC: host 9159 to container 9159, Traefik PathPrefix /tts/pocket-tts-std, Sablier.
# CG PRIMARY, internet SECONDARY only for pip transitive (pip job, not CG job).
# Template from CG Dockerfile, adapted for Pocket-TTS project.
# dev.sh is generic, do NOT change dev.sh. Dockerfile follows dev.sh decision.
# dev.sh passes wheels via build-context -> COPY .cg-local-pool/ /tmp/cg-wheels/
# Python version rule: FROM python:3.12-slim is source of truth. dev.sh reads FROM and CG fetches cp312 wheels. Never use host Python.
ARG CG_VERSION=1.0.0
ARG CG_AVAILABLE=0
FROM python:3.12-slim
ARG CG_VERSION
ARG CG_AVAILABLE
LABEL maintainer="xchaix74"
LABEL version="${CG_VERSION}"
LABEL description="Pocket-TTS STD CPU - Pocket-TTS 4.0.1, english_2026-10 WITH cloning, CPU"
ENV PYTHONUNBUFFERED=1
ENV PYTHONDONTWRITEBYTECODE=1
ENV SERVICE_PORT=9159
ENV CONFIG_PATH=config-english-std.yaml
WORKDIR /app
COPY .cg-local-pool/ /tmp/cg-wheels/
COPY requirements.txt requirements-tmp.txt
RUN if [ "${CG_AVAILABLE}" = "1" ]; then \
      echo "CG PRIMARY: CG_AVAILABLE=1, direct from CG wheels, transitive via pip"; \
      if ls /tmp/cg-wheels/*.whl 1>/dev/null 2>&1; then \
        echo "CG PRIMARY: step 1 pip install direct from CG --no-deps"; \
        pip install --no-index --find-links /tmp/cg-wheels -r requirements-tmp.txt --no-deps || exit 1; \
        echo "CG PRIMARY: step 2 pip resolves transitive from PyPI, direct already satisfied"; \
        pip install --no-cache-dir -r requirements-tmp.txt || exit 1; \
        echo "CG PRIMARY: pip install exit OK, verify imports"; \
        python3 -c "import sys; print(sys.version); import torch, sentencepiece, fastapi, safetensors; print('VERIFY OK torch', torch.__version__)" || exit 1; \
        pip check || exit 1; \
        echo "CG PRIMARY: pip OK + verify OK"; \
      else \
        echo "CG FAIL: CG_AVAILABLE=1 but no .whl in /tmp/cg-wheels. Stop build."; \
        exit 1; \
      fi; \
    else \
      echo "BOOTSTRAP: CG_AVAILABLE=0, internet pip allowed."; \
      pip install --no-cache-dir -r requirements-tmp.txt || exit 1; \
      echo "BOOTSTRAP: pip install exit OK, verify imports"; \
      python3 -c "import sys; print(sys.version); import torch, sentencepiece, fastapi, safetensors; print('VERIFY OK torch', torch.__version__)" || exit 1; \
      pip check || exit 1; \
      echo "BOOTSTRAP: pip OK + verify OK"; \
    fi
COPY pocket_tts/ /app/pocket_tts/
COPY app_main.py /app/app_main.py
COPY config-english-std.yaml /app/config-english-std.yaml
EXPOSE 9159
CMD ["python3", "-u", "app_main.py"]
