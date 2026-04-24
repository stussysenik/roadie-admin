## Why

The current workflow advice for remote Android and iOS work is accurate but still too manual. It depends on remembering long shell commands, manually copying artifacts, and mentally switching between Tailscale, Cloudflare, SSH, ADB, Flutter, and `ideviceinstaller`.

That is error-prone in the exact situations where reliability matters most: traveling, tethered networking, remote builders, and physical devices. The next requirement also adds an admin dashboard, which makes a tiny supervised web control plane a better fit than a native desktop shell.

## What Changes

- Add an Elixir app called `Roadie Admin` that exposes a minimal dashboard over HTTP.
- Support Android wireless ADB connect, `adb logcat`, and remote `flutter run`.
- Support iOS build-on-builder plus copy-and-install fallback flows for `Runner.app` or `.ipa`.
- Persist run history to disk so transcripts survive restarts.
- Support optional HTTP basic auth for safer exposure on a private network.
- Keep configuration in a small JSON file and ship SSH/VS Code templates for Tailscale and Cloudflare-backed setups.
- Add a macOS `launchd` install path so the dashboard can stay reachable without an open shell.
- Add a Tailscale Serve helper so the dashboard can stay private to the tailnet while binding only to localhost.
- Make iOS build transcripts readable by optionally piping build output through `xcbeautify`.

## Capabilities

### New Capabilities
- `remote-device-orchestration`: Plan and execute remote Android and iOS physical-device workflows safely.
- `admin-dashboard`: Provide a small web UI for previewing and triggering workflows.

## Impact

- Adds a new Elixir application with tests and a supervised dashboard.
- Adds a file-backed run store and run detail pages.
- Adds OpenSpec project context and a first change proposal.
- Adds reusable config templates and a validation script.
