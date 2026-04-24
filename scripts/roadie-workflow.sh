#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)

if [[ $# -lt 2 || $# -gt 4 ]]; then
  echo "usage: $0 <preview|execute> <workflow> [config] [app|ipa]" >&2
  exit 1
fi

cd "$ROOT_DIR"
mix run -e 'RoadieAdmin.CLI.main()' -- "$@"
