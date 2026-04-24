#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "install-macos-service.sh only supports macOS" >&2
  exit 1
fi

ROOT_DIR=$(cd "$(dirname "$0")/.." && pwd)
CONFIG_INPUT=${1:-"$ROOT_DIR/roadie.json"}
PORT_VALUE=${2:-${PORT:-4000}}
HOST_VALUE=${ROADIE_HOST:-127.0.0.1}
RUN_STORE_PATH=${ROADIE_RUN_STORE:-"$ROOT_DIR/var/roadie-runs.json"}
LABEL="com.stussysenik.roadie-admin"
PLIST_DIR="$HOME/Library/LaunchAgents"
PLIST_PATH="$PLIST_DIR/$LABEL.plist"
STDOUT_PATH="$ROOT_DIR/var/roadie.stdout.log"
STDERR_PATH="$ROOT_DIR/var/roadie.stderr.log"

if [[ ! -f "$CONFIG_INPUT" ]]; then
  echo "missing config: $CONFIG_INPUT" >&2
  exit 1
fi

CONFIG_PATH=$(cd "$(dirname "$CONFIG_INPUT")" && pwd)/$(basename "$CONFIG_INPUT")

mkdir -p "$PLIST_DIR" "$ROOT_DIR/var"

AUTH_BLOCK=""
if [[ -n "${ROADIE_ADMIN_USERNAME:-}" ]]; then
  AUTH_BLOCK="${AUTH_BLOCK}
    <key>ROADIE_ADMIN_USERNAME</key>
    <string>${ROADIE_ADMIN_USERNAME}</string>"
fi

if [[ -n "${ROADIE_ADMIN_PASSWORD:-}" ]]; then
  AUTH_BLOCK="${AUTH_BLOCK}
    <key>ROADIE_ADMIN_PASSWORD</key>
    <string>${ROADIE_ADMIN_PASSWORD}</string>"
fi

cat >"$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
  <dict>
    <key>Label</key>
    <string>${LABEL}</string>
    <key>ProgramArguments</key>
    <array>
      <string>${ROOT_DIR}/scripts/start-roadie.sh</string>
      <string>${CONFIG_PATH}</string>
    </array>
    <key>WorkingDirectory</key>
    <string>${ROOT_DIR}</string>
    <key>EnvironmentVariables</key>
    <dict>
      <key>PORT</key>
      <string>${PORT_VALUE}</string>
      <key>ROADIE_CONFIG</key>
      <string>${CONFIG_PATH}</string>
      <key>ROADIE_HOST</key>
      <string>${HOST_VALUE}</string>
      <key>ROADIE_RUN_STORE</key>
      <string>${RUN_STORE_PATH}</string>${AUTH_BLOCK}
    </dict>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>${STDOUT_PATH}</string>
    <key>StandardErrorPath</key>
    <string>${STDERR_PATH}</string>
  </dict>
</plist>
EOF

launchctl bootout "gui/$(id -u)" "$PLIST_PATH" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$(id -u)" "$PLIST_PATH"
launchctl kickstart -k "gui/$(id -u)/${LABEL}"

echo "Installed ${LABEL}"
echo "Config: ${CONFIG_PATH}"
echo "Logs: ${STDOUT_PATH} and ${STDERR_PATH}"
echo "Local URL: http://${HOST_VALUE}:${PORT_VALUE}"
