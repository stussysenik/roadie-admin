# Roadie Admin

`Roadie Admin` is a low-overhead Elixir control plane for remote physical-device work. It uses OTP supervision, durable run history, and a server-rendered dashboard instead of a native desktop shell or a frontend build pipeline.

The app does three things:

- previews or triggers Android wireless ADB flows on a remote builder over SSH
- previews or triggers remote `flutter run` sessions against the connected Android device
- previews or triggers iOS build-copy-install fallback workflows across a builder host and a road machine

## Why Elixir Instead Of Rust/Iced

Rust and `iced` are fine when the product is a local native client. Your spec shifted toward an admin dashboard and reliability. For that, Elixir is the better equivalent:

- fewer lines for a supervised control plane
- easier long-running job orchestration
- server-rendered dashboard without a frontend build stack
- optional auth and file-backed run history without extra infrastructure
- transport stays in SSH config, so Tailscale and Cloudflare both fit cleanly

## What This App Now Optimizes For

- one durable place to preview commands and inspect transcripts
- one browser-safe control plane for your ThinkPad or Mac
- one stack I would still trust to be maintainable in 2030

## How It Works

Roadie Admin is intentionally simple:

1. The ThinkPad is the operator surface.
2. The Mac is the build worker.
3. The dashboard generates a command plan first.
4. When you execute, the app runs that plan through SSH or local copy steps.
5. Output is streamed into a durable run transcript.
6. The run detail page becomes the shared source of truth for what happened.

The app does not replace Flutter, ADB, Xcode, or `ideviceinstaller`. It orchestrates them and records the result.

## Two Points Of View

### ThinkPad POV

From the ThinkPad, this app is your remote build cockpit:

- open the dashboard or run the shell wrapper
- preview `doctor`, `android_connect`, `android_run`, `ios_build`, or `ios_install`
- execute only after the generated command plan looks right
- read the transcript and errors without depending on ThinkPad hardware for the actual compile

This is the low-power laptop view: control, inspect, retry.

### Mac POV

From the Mac, this app is a build appliance:

- it owns the real toolchain: Flutter, Xcode, `adb`, signing, artifact generation
- it receives work over SSH-targeted plans
- it does the expensive compilation and signing steps
- it hands logs and artifacts back into the durable run ledger

This is the heavy-machine view: compile, sign, ship output.

## Run It

```bash
cp templates/roadie.example.json roadie.json
mix deps.get
ROADIE_CONFIG=roadie.json mix run --no-halt
```

Then open `http://localhost:4000`.

To protect the dashboard with HTTP basic auth:

```bash
export ROADIE_ADMIN_USERNAME=roadie
export ROADIE_ADMIN_PASSWORD='change-me'
ROADIE_CONFIG=roadie.json mix run --no-halt
```

If Roadie runs on the same Mac that does the builds, point `builder.sshTarget` at `mac-self` from [templates/ssh_config.example](templates/ssh_config.example). That keeps the planner honest: it still goes through SSH, but the builder target resolves back to the local Mac.

## Keep It Always Reachable On The Mac

Roadie does not need a terminal window left open forever. The safer setup is:

- run the app on the Mac
- keep it bound to `127.0.0.1`
- install it as a user `launchd` agent
- expose it privately over Tailscale Serve

Install the service on the Mac:

```bash
cp templates/roadie.example.json roadie.json
export ROADIE_ADMIN_USERNAME=roadie
export ROADIE_ADMIN_PASSWORD='change-me'
./scripts/install-macos-service.sh ./roadie.json 4000
```

That writes `~/Library/LaunchAgents/com.stussysenik.roadie-admin.plist`, restarts it under `launchd`, and logs to `var/roadie.stdout.log` and `var/roadie.stderr.log`.

Remove the service later with:

```bash
./scripts/uninstall-macos-service.sh
```

## Access It Over Tailscale

Roadie now binds to `127.0.0.1` by default. That is intentional: Tailscale Serve is safer when the backend only listens on localhost.

On the Mac, publish the dashboard privately to the tailnet:

```bash
./scripts/configure-tailscale-serve.sh 4000
```

Then read the URL from:

```bash
tailscale serve status
```

From the ThinkPad, open the HTTPS Serve URL that command prints. This keeps Roadie private to the tailnet and avoids exposing the dashboard to the LAN by accident.

If you deliberately want direct port access instead of Serve, set `ROADIE_HOST=0.0.0.0` before starting the app or installing the service. That is less safe and not the default recommendation.

## Readable iOS Build Logs

Roadie does not parse Xcode logs itself. It streams whatever the builder prints. For remote readability, install `xcbeautify` on the Mac:

```bash
brew install xcbeautify
```

Then keep `"logFormatter": "xcbeautify"` in `roadie.json`. The iOS build workflow will run the build through a `set -o pipefail` pipeline so the transcript stays readable without hiding failures.

## Two-Shell Test

If you want the lowest-friction handoff between this machine and your ThinkPad, use the scripts:

1. Sync the project privately over SSH from this shell:

```bash
./scripts/sync-roadie.sh road-thinkpad ~/apps/roadie-admin
```

2. Start the dashboard on the ThinkPad:

```bash
cd ~/apps/roadie-admin
cp templates/roadie.example.json roadie.json
./scripts/start-roadie.sh
```

3. From either machine, preview a workflow from the shell without opening the browser:

```bash
./scripts/roadie-workflow.sh preview doctor roadie.json
./scripts/roadie-workflow.sh preview android_connect roadie.json
./scripts/roadie-workflow.sh execute android_connect roadie.json
```

If you still want the browser flow, keep `./scripts/start-roadie.sh` running and open `http://localhost:4000`.

## Headless Simulation

To simulate the dashboard flow without opening a browser:

```bash
./scripts/smoke-headless.sh
```

That script:

- boots the app on a temporary port
- waits for `/healthz`
- fetches the dashboard
- posts a preview `doctor` action
- follows the redirect into the generated run page
- verifies the run transcript page renders

It is the closest thing to a browserless end-to-end check in the current stack.

## Config

The app reads a JSON file matching [templates/roadie.example.json](templates/roadie.example.json).

- `builder.sshTarget`: SSH alias for the Mac or Linux build machine
- `builder.projectPath`: remote app path used for Flutter or iOS builds
- `android.deviceIP` and `android.adbPort`: wireless debugging endpoint reachable from the builder
- `ios.logFormatter`: optional readable build pipeline such as `xcbeautify`
- `ios.installer.sshTarget`: road machine with the iPhone physically attached
- `sshOptions`: shared options passed into `ssh` and `scp`

Optional environment variables:

- `ROADIE_HOST`: bind host for the dashboard, defaults to `127.0.0.1`
- `ROADIE_RUN_STORE`: path for the durable run history JSON file
- `ROADIE_ADMIN_USERNAME`: dashboard basic-auth username
- `ROADIE_ADMIN_PASSWORD`: dashboard basic-auth password

Transport examples for both Tailscale and Cloudflare live in [templates/ssh_config.example](templates/ssh_config.example).

## Validation

```bash
./repro.sh
```
