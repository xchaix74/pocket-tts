#!/usr/bin/env bash
# dev.sh - 1 fail untuk semua bahasa. Compartments, bukan banyak fail.
# Usage: ./scripts/dev.sh install|build|status|selftest [--lang py|c|cpp|go|rust|node|auto]
# COMMON 1 kali saja, REGION 1 bahasa 1 compartment, DISPATCHER pilih region.
# CG: pool first, CG_AVAILABLE=1 guna CG, CG_AVAILABLE=0 bypass internet.
# Verify is file existence, never grep stdout.
# English only in code, comments, logs.
# Python version rule: Dockerfile decides target Python via FROM python:X.Y, dev.sh reads it and passes --python-version to CG. Never use host Python.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERVICE_NAME="${SERVICE_NAME:-c-service}"
IMAGE_NAME="${IMAGE_NAME:-c-service}"
CONTAINER_NAME="${CONTAINER_NAME:-c-service}"
SERVICE_PORT="${SERVICE_PORT:-8000}"
CG_URL="${CG_URL:-http://127.0.0.1:8440}"
CG_HEALTH_URL="${CG_URL}/api/health"
CG_CONFIG_URL="${CG_URL}/api/config"
CG_FETCH_PY="${CG_FETCH_PY:-/opt/04-my-apps/central-guardian/tools/cg-fetch.py}"
CG_POOL_DIR_DEFAULT="/opt/04-my-apps/cg-cache/pool"
BUILD_DIR="${ROOT}/.cg-build-debs"
LOCAL_POOL_DIR="${ROOT}/.cg-local-pool"
# Baca FROM dalam Dockerfile -> distro target, bukan host
# ubuntu:24.04 -> noble, ubuntu:22.04 -> jammy, debian:12 -> bookworm
detect_distro() {
  local from_line=""
  from_line=$(grep -i "^FROM" "$1" | head -1 | awk '{print $2}')
  case "$from_line" in
    *ubuntu:24.04*|*ubuntu:noble*) echo "noble" ;;
    *ubuntu:22.04*|*ubuntu:jammy*) echo "jammy" ;;
    *ubuntu:20.04*|*ubuntu:focal*) echo "focal" ;;
    *debian:12*|*debian:bookworm*) echo "bookworm" ;;
    *debian:11*|*debian:bullseye*) echo "bullseye" ;;
    *) echo "noble" ;;
  esac
}
# Baca FROM dalam Dockerfile -> Python version target, bukan host
# python:3.12-slim -> 3.12, python:3.12.4 -> 3.12, python:3.10-slim -> 3.10
# ubuntu:24.04 / debian:12 / golang:1.22 -> "" (no Python, CG no filter)
detect_python_version() {
  local dockerfile="${1:-${ROOT}/Dockerfile}"
  local from_line=""
  from_line=$(grep -i "^FROM" "$dockerfile" | head -1 | awk '{print $2}' || true)
  case "$from_line" in
    *python:*)
      local ver="${from_line#*python:}"
      ver="${ver%%-*}"
      ver="${ver%%/*}"
      ver="$(echo "$ver" | cut -d. -f1,2)"
      echo "$ver"
      ;;
    *) echo "" ;;
  esac
}
trap 'cleanup_build' EXIT
DC_CENTRAL="${DC_CENTRAL:-${ROOT}/../docker-compose.yml}"
OLD_IMAGE_ID=""
LANG_REQ="auto"
log() { echo "[dev.sh] $*"; }
warn() { echo "[dev.sh][WARN] $*" >&2; }
die() { echo "[dev.sh][ERROR] $*" >&2; exit 1; }
# ============ COMMON ============
detect_dockerfile() {
  if [ ! -f "${ROOT}/Dockerfile" ]; then die "Dockerfile not found at ${ROOT}/Dockerfile"; fi
  log "Dockerfile OK: ${ROOT}/Dockerfile"
}
detect_service() { log "Service: ${SERVICE_NAME} image=${IMAGE_NAME} container=${CONTAINER_NAME} port=${SERVICE_PORT} lang=${LANG_REQ}"; }
CG_AVAILABLE=0
CG_STATUS="FAIL"
detect_cg() {
  log "Detect CG: asking ${CG_HEALTH_URL} ..."
  if curl -sf --max-time 5 "${CG_HEALTH_URL}" >/dev/null 2>&1; then CG_AVAILABLE=1; CG_STATUS="OK"; log "CG status OK - Using CG."; else CG_AVAILABLE=0; CG_STATUS="FAIL"; warn "CG status FAIL - bypass, fly internet first (bootstrap)."; fi
  log "CG_AVAILABLE=${CG_AVAILABLE} CG_STATUS=${CG_STATUS}"
}
fetch_cg_config() {
  if [ "${CG_AVAILABLE}" = "1" ]; then
    log "Fetch CG config: ${CG_CONFIG_URL}"
    if curl -sf --max-time 5 "${CG_CONFIG_URL}" -o /tmp/cg-config.json 2>/dev/null; then log "CG config OK"; head -c 500 /tmp/cg-config.json; echo ""; else warn "CG config read failed, continuing."; fi
  else log "Bypass: CG not up, skipping fetch_cg_config."; fi
}
cleanup_build() { mkdir -p "${BUILD_DIR}"; rm -f "${BUILD_DIR}"/*.deb "${BUILD_DIR}"/*.whl "${BUILD_DIR}"/*.whl.sha1 "${BUILD_DIR}"/*.tgz "${BUILD_DIR}"/.keep 2>/dev/null || true; touch "${BUILD_DIR}/.gitkeep"; log "Cleanup: build files removed, .gitkeep kept."; }
capture_old_image() {
  OLD_IMAGE_ID="$(docker images --format "{{.ID}} {{.Repository}}:{{.Tag}}" 2>/dev/null | grep -F "${IMAGE_NAME}" | head -1 | cut -d " " -f 1 || true)"
  if [ -n "${OLD_IMAGE_ID}" ]; then log "Old image captured: ${IMAGE_NAME} ID=${OLD_IMAGE_ID}"; else log "Old image: none, first build."; fi
}
do_build() { log "Build: docker buildx build --build-arg CG_AVAILABLE=${CG_AVAILABLE} -t ${IMAGE_NAME} ${ROOT}"; (cd "${ROOT}" && docker buildx build --build-arg CG_AVAILABLE="${CG_AVAILABLE}" -t "${IMAGE_NAME}" .); log "Build OK: ${IMAGE_NAME}"; }
do_prune() {
  log "Prune: stopping ${CONTAINER_NAME} if present."; docker stop "${CONTAINER_NAME}" 2>/dev/null || true; docker rm "${CONTAINER_NAME}" 2>/dev/null || true
  NEW_IMAGE_ID="$(docker images --format "{{.ID}} {{.Repository}}:{{.Tag}}" 2>/dev/null | grep -F "${IMAGE_NAME}" | head -1 | cut -d " " -f 1 || true)"
  if [ -n "${OLD_IMAGE_ID}" ] && [ -n "${NEW_IMAGE_ID}" ] && [ "${OLD_IMAGE_ID}" != "${NEW_IMAGE_ID}" ]; then log "Prune: removing old ID=${OLD_IMAGE_ID}"; docker rmi "${OLD_IMAGE_ID}" 2>/dev/null || true; else log "Prune: old same as new or none, skip rmi."; fi
  docker image prune -f 2>/dev/null || true; docker builder prune -f 2>/dev/null || true; log "Prune: done."
}
do_start() {
  if [ -f "${DC_CENTRAL}" ] && grep -q "^  ${SERVICE_NAME}:" "${DC_CENTRAL}"; then log "Start via DC central: ${SERVICE_NAME}"; if (cd "${ROOT}/.." && docker compose up -d "${SERVICE_NAME}"); then log "Start OK via DC central."; return 0; fi; warn "DC central start failed, fallback docker run."; fi
  log "Start via docker run: port ${SERVICE_PORT}."; docker run -d --name "${CONTAINER_NAME}" --restart unless-stopped -p ${SERVICE_PORT}:${SERVICE_PORT} "${IMAGE_NAME}"
}
do_selftest() {
  log "Selftest: health + status only. No stop, no start, no remove."
  do_status
  i=0
  while [ "${i}" -lt 30 ]; do
    if curl -sf --max-time 5 "http://127.0.0.1:${SERVICE_PORT}/health"; then
      echo ""
      log "Selftest OK: /health answered."
      do_status
      return 0
    fi
    i=$((i + 1))
    sleep 2
  done
  warn "Selftest FAIL: /health did not answer after 60s."
  do_status
  return 1
}
do_status() { log "Status:"; docker ps --filter "name=${CONTAINER_NAME}" --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}' || true; }
# ============ REGION_PY ============
collect_specs_py() {
  log "Collect specs PY: CG_AVAILABLE=${CG_AVAILABLE}"
  mkdir -p "${BUILD_DIR}"; touch "${BUILD_DIR}/.gitkeep"
  mkdir -p "${LOCAL_POOL_DIR}"
  if [ "${CG_AVAILABLE}" != "1" ]; then log "Bypass: CG not up. Dockerfile pip install internet."; return 0; fi
  if [ ! -f "${ROOT}/requirements.txt" ] && [ ! -f "${ROOT}/requirements-lock.yaml" ] && [ ! -f "${ROOT}/requirements-lock.yml" ]; then log "PY: no requirements.txt, no lock, skip."; return 0; fi
  LOCK_FILE=""
  if [ -f "${ROOT}/requirements-lock.yaml" ]; then LOCK_FILE="${ROOT}/requirements-lock.yaml"; log "PY: lock file ${LOCK_FILE}";
  elif [ -f "${ROOT}/requirements-lock.yml" ]; then LOCK_FILE="${ROOT}/requirements-lock.yml"; log "PY: lock file ${LOCK_FILE}";
  elif [ -f "${ROOT}/requirements.txt" ]; then
    if python3 -c "import sys; lines=[l.strip() for l in open(sys.argv[1]) if l.strip() and not l.strip().startswith('#')]; sys.exit(0 if lines and all('==' in l and '>=' not in l and '<=' not in l and '~=' not in l for l in lines) else 1)" "${ROOT}/requirements.txt"; then LOCK_FILE="${ROOT}/requirements.txt"; log "PY: using requirements.txt as lock, all pins exact =="; else warn "CG FAIL: requirements.txt has non-exact pins, need requirements-lock.yaml with == pins. Dockerfile will pip install internet."; return 0; fi
  fi
  if [ -z "${LOCK_FILE}" ]; then log "PY: no lock file, skip."; return 0; fi
  CG_FETCH_DIR="$(dirname "${CG_FETCH_PY}")"
  LOCK_N="$(python3 -c "import sys; sys.path.insert(0, sys.argv[1]); from cg_fetch_core import parse_lock; print(len(parse_lock(sys.argv[2])))" "${CG_FETCH_DIR}" "${LOCK_FILE}")"
  if [ -z "${LOCK_N}" ] || [ "${LOCK_N}" = "0" ]; then die "CG FAIL: lock ${LOCK_FILE} has 0 packages, check lock format"; fi
  PY_VERSION="$(detect_python_version "${ROOT}/Dockerfile" || true)"
  if [ -n "${PY_VERSION}" ]; then log "PY: target Python from Dockerfile FROM = ${PY_VERSION} (not host)"; else log "PY: no Python in Dockerfile FROM, CG no Python filter"; fi
  log "PY: lock N=${LOCK_N} file=${LOCK_FILE} out=${LOCAL_POOL_DIR} python=${PY_VERSION}"
  rm -f "${LOCAL_POOL_DIR}"/*.whl "${LOCAL_POOL_DIR}"/*.whl.sha1 2>/dev/null || true
  if ! python3 "${CG_FETCH_PY}" --type wheels --lock "${LOCK_FILE}" --out "${LOCAL_POOL_DIR}" --pool "${CG_POOL_DIR_DEFAULT}" --python-version "${PY_VERSION}"; then die "CG FAIL: cg-fetch wheels failed for lock ${LOCK_FILE}"; fi
  shopt -s nullglob
  WHL_FILES=( "${LOCAL_POOL_DIR}"/*.whl )
  WHL_COUNT=${#WHL_FILES[@]}
  shopt -u nullglob
  if [ "${WHL_COUNT}" != "${LOCK_N}" ]; then die "CG FAIL: wheels count ${WHL_COUNT} != lock N=${LOCK_N} in ${LOCAL_POOL_DIR}"; fi
  for whl in "${WHL_FILES[@]}"; do if [ ! -f "${whl}.sha1" ]; then die "CG FAIL: missing sidecar ${whl}.sha1"; fi; done
  log "CG OK: PY wheels ${WHL_COUNT}/${LOCK_N} materialized in ${LOCAL_POOL_DIR} for Python ${PY_VERSION}"
  ls -l "${LOCAL_POOL_DIR}/" || true
}
# ============ REGION_C ============
collect_specs_c() {
  log "Collect specs C: CG_AVAILABLE=${CG_AVAILABLE}"
  mkdir -p "${BUILD_DIR}"; rm -f "${BUILD_DIR}"/*.deb 2>/dev/null || true; touch "${BUILD_DIR}/.gitkeep"
  if [ "${CG_AVAILABLE}" != "1" ]; then log "Bypass: CG not up. Dockerfile apt-get internet."; return 0; fi
  APT_LIST=""; if [ -f "${ROOT}/apt-requirements.txt" ]; then APT_LIST="$(grep -v '^#' "${ROOT}/apt-requirements.txt" | grep -v '^$' | tr '\n' ' ')"; elif [ -f "${ROOT}/apt.txt" ]; then APT_LIST="$(grep -v '^#' "${ROOT}/apt.txt" | grep -v '^$' | tr '\n' ' ')"; else APT_LIST="$(grep -o 'apt-get install[^&;]*' "${ROOT}/Dockerfile" 2>/dev/null | head -1 | sed 's/apt-get install//; s/-y//g; s/--no-install-recommends//g' || true)"; fi
  if [ -z "${APT_LIST}" ]; then log "C: no apt list, Dockerfile apt-get."; return 0; fi
  log "Apt list: ${APT_LIST}"
  for pkg in ${APT_LIST}; do if python3 "${CG_FETCH_PY}" --type apt --distro $(detect_distro "${ROOT}/Dockerfile") --pkg "${pkg}" --out "${BUILD_DIR}" --pool "${CG_POOL_DIR_DEFAULT}"; then if ls "${BUILD_DIR}"/*.deb >/dev/null 2>&1; then log "CG OK: apt ${pkg} - .deb exists"; else warn "CG FAIL: apt ${pkg} - said OK but no .deb, fallback internet."; fi; else warn "CG FAIL: apt ${pkg}, fallback internet."; fi; done
  ls -l "${BUILD_DIR}/" || true
}
# ============ REGION_CPP ============
collect_specs_cpp() { log "Collect specs CPP: same apt as C, plus cmake."; collect_specs_c; if [ -f "${ROOT}/CMakeLists.txt" ]; then log "CPP: CMakeLists.txt found."; elif [ -f "${ROOT}/Makefile" ]; then log "CPP: Makefile fallback."; else log "CPP: no CMakeLists/Makefile found."; fi; }
# ============ REGION_GO ============
collect_specs_go() {
  log "Collect specs GO: CG_AVAILABLE=${CG_AVAILABLE}"
  if [ "${CG_AVAILABLE}" != "1" ]; then log "Bypass: CG not up. Dockerfile go mod download internet."; return 0; fi
  if [ ! -f "${ROOT}/go.mod" ]; then log "GO: no go.mod, skip."; return 0; fi
  log "GO: go.mod found. Backend not yet built."
  warn "CG FAIL: --type go not yet built. No fake OK. Dockerfile will go mod download internet."
}
# ============ REGION_RUST ============
collect_specs_rust() {
  log "Collect specs RUST: CG_AVAILABLE=${CG_AVAILABLE}"
  if [ "${CG_AVAILABLE}" != "1" ]; then log "Bypass: CG not up. Dockerfile cargo fetch internet."; return 0; fi
  if [ ! -f "${ROOT}/Cargo.toml" ]; then log "RUST: no Cargo.toml, skip."; return 0; fi
  warn "CG FAIL: --type cargo not yet built. No fake OK. Dockerfile will cargo fetch internet."
}
# ============ REGION_NODE ============
collect_specs_node() {
  log "Collect specs NODE: CG_AVAILABLE=${CG_AVAILABLE}"
  if [ "${CG_AVAILABLE}" != "1" ]; then log "Bypass: CG not up. Dockerfile npm install internet."; return 0; fi
  if [ ! -f "${ROOT}/package.json" ]; then log "NODE: no package.json, skip."; return 0; fi
  warn "CG FAIL: --type npm not yet built. No fake OK. Dockerfile will npm install internet."
}
# ============ DISPATCHER ============
detect_lang() {
  if [ "${LANG_REQ}" != "auto" ]; then echo "${LANG_REQ}"; return 0; fi
  if [ -f "${ROOT}/requirements.txt" ]; then echo "py"; elif [ -f "${ROOT}/CMakeLists.txt" ]; then echo "cpp"; elif [ -f "${ROOT}/go.mod" ]; then echo "go"; elif [ -f "${ROOT}/Cargo.toml" ]; then echo "rust"; elif [ -f "${ROOT}/package.json" ]; then echo "node"; elif [ -f "${ROOT}/Makefile" ]; then echo "c"; else echo "c"; fi
}
run_collect() {
  L="$(detect_lang)"; log "Lang detected: ${L} (req=${LANG_REQ})"
  case "${L}" in py) collect_specs_py ;; c) collect_specs_c ;; cpp) collect_specs_cpp ;; go) collect_specs_go ;; rust) collect_specs_rust ;; node) collect_specs_node ;; *) die "Unknown lang ${L}" ;; esac
}
# ============ MAIN ============
cmd="${1:-install}"
shift || true
while [ $# -gt 0 ]; do case "$1" in --lang) LANG_REQ="${2:-auto}"; shift 2 ;; --lang=*) LANG_REQ="${1#--lang=}"; shift ;; *) shift ;; esac; done
case "${cmd}" in
  install) detect_dockerfile; detect_service; detect_cg; fetch_cg_config; run_collect; capture_old_image; do_build; cleanup_build; do_prune; do_start; do_selftest || true; do_status ;;
  build) detect_dockerfile; detect_service; detect_cg; fetch_cg_config; run_collect; capture_old_image; do_build; cleanup_build; do_prune; do_selftest || true; do_status ;;
  status) do_status ;;
  selftest) do_selftest ;;
  *) echo "Usage: $0 install|build|status|selftest [--lang py|c|cpp|go|rust|node|auto]"; exit 1 ;;
esac
