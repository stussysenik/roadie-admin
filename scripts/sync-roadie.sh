#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "usage: $0 <ssh-target> [remote-dir]" >&2
  exit 1
fi

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
SSH_TARGET=$1
REMOTE_DIR=${2:-~/apps/roadie-admin}

shell_quote() {
  printf "'%s'" "${1//\'/\'\"\'\"\'}"
}

REMOTE_DIR_QUOTED=$(shell_quote "$REMOTE_DIR")

cd "$ROOT_DIR"
COPYFILE_DISABLE=1 tar \
  --exclude='./.git' \
  --exclude='./_build' \
  --exclude='./deps' \
  --exclude='./roadie.json' \
  --exclude='./.DS_Store' \
  -czf - . \
  | ssh "$SSH_TARGET" "mkdir -p $REMOTE_DIR_QUOTED && tar -xzf - -C $REMOTE_DIR_QUOTED"

echo "synced to $SSH_TARGET:$REMOTE_DIR"
echo "next on $SSH_TARGET: cd $REMOTE_DIR && ./scripts/start-roadie.sh"
