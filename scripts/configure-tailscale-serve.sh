#!/usr/bin/env bash
set -euo pipefail

LOCAL_PORT=${1:-${PORT:-4000}}

if ! command -v tailscale >/dev/null 2>&1; then
  echo "missing executable: tailscale" >&2
  exit 1
fi

tailscale serve --bg "${LOCAL_PORT}"
tailscale serve status
