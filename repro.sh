#!/bin/sh
set -eu

mix deps.get
mix test
bash -n scripts/start-roadie.sh
bash -n scripts/roadie-workflow.sh
bash -n scripts/sync-roadie.sh
bash -n scripts/smoke-headless.sh
bash -n scripts/install-macos-service.sh
bash -n scripts/uninstall-macos-service.sh
bash -n scripts/configure-tailscale-serve.sh
./scripts/roadie-workflow.sh preview doctor templates/roadie.example.json >/dev/null
./scripts/smoke-headless.sh templates/roadie.example.json >/dev/null

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT INT TERM
mkdir -p "$tmp_dir/bin" "$tmp_dir/home"

cat >"$tmp_dir/bin/launchctl" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$ROADIE_LAUNCHCTL_LOG"
exit 0
EOF

cat >"$tmp_dir/bin/tailscale" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"$ROADIE_TAILSCALE_LOG"
if [ "$1" = "serve" ] && [ "${2:-}" = "status" ]; then
  printf '%s\n' 'https://roadie.example.ts.net'
fi
exit 0
EOF

chmod +x "$tmp_dir/bin/launchctl" "$tmp_dir/bin/tailscale"

ROADIE_LAUNCHCTL_LOG="$tmp_dir/launchctl.log" \
HOME="$tmp_dir/home" \
PATH="$tmp_dir/bin:$PATH" \
ROADIE_ADMIN_USERNAME=roadie \
ROADIE_ADMIN_PASSWORD=change-me \
./scripts/install-macos-service.sh templates/roadie.example.json 4100 >/dev/null

plist_path="$tmp_dir/home/Library/LaunchAgents/com.stussysenik.roadie-admin.plist"
test -f "$plist_path"
grep -q '<string>4100</string>' "$plist_path"
grep -q '<string>127.0.0.1</string>' "$plist_path"
grep -q 'ROADIE_ADMIN_USERNAME' "$plist_path"
grep -q 'bootstrap' "$tmp_dir/launchctl.log"

ROADIE_LAUNCHCTL_LOG="$tmp_dir/launchctl.log" \
HOME="$tmp_dir/home" \
PATH="$tmp_dir/bin:$PATH" \
./scripts/uninstall-macos-service.sh >/dev/null

test ! -f "$plist_path"

ROADIE_TAILSCALE_LOG="$tmp_dir/tailscale.log" \
PATH="$tmp_dir/bin:$PATH" \
./scripts/configure-tailscale-serve.sh 4100 >/dev/null

grep -q 'serve --bg 4100' "$tmp_dir/tailscale.log"
grep -q 'serve status' "$tmp_dir/tailscale.log"

ROADIE_CONFIG=templates/roadie.example.json mix run -e '
  {:ok, config} = RoadieAdmin.Config.load(System.get_env("ROADIE_CONFIG"))
  {:ok, plan} = RoadieAdmin.Planner.plan(:plan_all, config, %{})
  IO.puts(RoadieAdmin.Runner.render(plan))
' >/dev/null
openspec validate --all --strict --no-interactive
