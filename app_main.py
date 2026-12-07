# app_main.py
# Thin wrapper only. Owner logic untouched.
# Purpose: start owner Pocket-TTS serve with STD config and local shared model.
# Owner server already exposes GET /health and POST /tts.
# This file only reads CONFIG_PATH and SERVICE_PORT, checks config exists,
# then execs owner CLI. No server logic duplicated here.
# Central DC: container listens on 9159, host maps 9159 to 9159.
# English only in code, comments, logs.
# All paths are relative to WORKDIR. No absolute path in this file.

import os
import sys

def main():
    config_path = os.getenv("CONFIG_PATH", "config-english-std.yaml")
    port = os.getenv("SERVICE_PORT", "9159")
    if not os.path.isfile(config_path):
        print("[app_main] ERROR: config not found: " + config_path)
        print("[app_main] ERROR: mount shared model to model and keep config at config-english-std.yaml")
        return 1
    print("[app_main] Starting owner serve, config=" + config_path + " port=" + port)
    os.execvp(
        sys.executable,
        [
            sys.executable,
            "-m",
            "pocket_tts",
            "serve",
            "--host",
            "0.0.0.0",
            "--port",
            port,
            "--config",
            config_path,
        ],
    )
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
