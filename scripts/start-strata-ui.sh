#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PORT="${STRATA_PORT:-8791}"
BIND="${STRATA_BIND:-${STRATA_HOST:-127.0.0.1}}"
NO_BROWSER="${STRATA_NO_BROWSER:-0}"

# Preflight: verify Polaris /dev/kfd + /dev/dri access
if [ ! -r /dev/kfd ] || [ ! -w /dev/kfd ]; then
  echo "WARNING: /dev/kfd is not readable/writable by user '$USER'." >&2
  echo "Fix once, then log out and back in:" >&2
  echo "  sudo usermod -aG render,video $USER" >&2
fi

export STRATA_GFX803_RUNTIME="$ROOT/runtime"
export STRATA_CONTROL_DIR="$ROOT/control"
export STRATA_COMPONENTS_DIR="${STRATA_COMPONENTS_DIR:-$ROOT/components}"
export STRATA_REAL_ENGINE=1
export STRATA_ENGINE_BACKEND=hip
export STRATA_PORT="$PORT"
export STRATA_BIND="$BIND"
export STRATA_DIST="$ROOT/host/dist"

URL_HOST="$BIND"
[ "$URL_HOST" = "0.0.0.0" ] && URL_HOST="127.0.0.1"
URL="http://${URL_HOST}:${PORT}/"
echo "Starting Strata 0.2.42 UI for AMD Polaris (gfx803) at ${URL}"
echo "Press Ctrl+C to stop."

if [ "$NO_BROWSER" != "1" ] && command -v xdg-open >/dev/null 2>&1; then
  (
    for _ in $(seq 1 30); do
      if curl -fsS "${URL}api/health" >/dev/null 2>&1 || curl -fsS "${URL}" >/dev/null 2>&1; then
        xdg-open "$URL" >/dev/null 2>&1 || true
        break
      fi
      sleep 0.5
    done
  ) &
fi

exec "$ROOT/node/node" "$ROOT/host/server/index.mjs" --dist "$ROOT/host/dist" "$@"
