#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
PORT_VALUE=${PORT:-4123}
CONFIG_PATH=${1:-"$ROOT_DIR/templates/roadie.example.json"}
RUN_STORE_PATH=${ROADIE_RUN_STORE:-"$ROOT_DIR/tmp/headless-runs.json"}
BASE_URL="http://127.0.0.1:${PORT_VALUE}"
SERVER_LOG="$ROOT_DIR/tmp/headless-server.log"
COOKIE_JAR="$ROOT_DIR/tmp/headless-cookies.txt"

mkdir -p "$ROOT_DIR/tmp"
rm -f "$SERVER_LOG" "$COOKIE_JAR" "$RUN_STORE_PATH"

cd "$ROOT_DIR"

ROADIE_CONFIG="$CONFIG_PATH" ROADIE_RUN_STORE="$RUN_STORE_PATH" ROADIE_HOST="127.0.0.1" PORT="$PORT_VALUE" mix run --no-halt >"$SERVER_LOG" 2>&1 &
SERVER_PID=$!

cleanup() {
  if kill -0 "$SERVER_PID" 2>/dev/null; then
    kill "$SERVER_PID" 2>/dev/null || true
    wait "$SERVER_PID" 2>/dev/null || true
  fi
}

trap cleanup EXIT

for _ in $(seq 1 50); do
  if curl -fsS "$BASE_URL/healthz" >/dev/null 2>&1; then
    break
  fi
  sleep 0.2
done

if command -v lsof >/dev/null 2>&1; then
  lsof -nP -iTCP:"$PORT_VALUE" -sTCP:LISTEN | grep -q "127.0.0.1:$PORT_VALUE"
fi

curl -fsS "$BASE_URL/" -o "$ROOT_DIR/tmp/headless-dashboard.html"
grep -q "Roadie Admin" "$ROOT_DIR/tmp/headless-dashboard.html"
grep -q "Run Ledger" "$ROOT_DIR/tmp/headless-dashboard.html"

response_headers=$(mktemp)
curl -fsS -D "$response_headers" \
  -H "content-type: application/x-www-form-urlencoded" \
  -X POST \
  -d "mode=preview" \
  "$BASE_URL/actions/doctor" \
  -o /dev/null

location=$(awk '/^location:/ {print $2}' "$response_headers" | tr -d '\r')
rm -f "$response_headers"

if [[ -z "$location" ]]; then
  echo "missing redirect location from preview action" >&2
  exit 1
fi

curl -fsS "$BASE_URL$location" -o "$ROOT_DIR/tmp/headless-run.html"
grep -q "Run Detail" "$ROOT_DIR/tmp/headless-run.html"
grep -q "Doctor" "$ROOT_DIR/tmp/headless-run.html"
grep -q "Preview mode" "$ROOT_DIR/tmp/headless-run.html"

echo "headless smoke test passed at $BASE_URL"
