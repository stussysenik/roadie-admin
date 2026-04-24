#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
CONFIG_PATH=${1:-"$ROOT_DIR/roadie.json"}
PORT_VALUE=${PORT:-4000}

if [[ ! -f "$CONFIG_PATH" ]]; then
  echo "missing config: $CONFIG_PATH" >&2
  exit 1
fi

cd "$ROOT_DIR"

if [[ ! -d "$ROOT_DIR/deps" || ! -d "$ROOT_DIR/_build" ]]; then
  mix deps.get
fi

ROADIE_CONFIG="$CONFIG_PATH" PORT="$PORT_VALUE" mix run --no-halt
