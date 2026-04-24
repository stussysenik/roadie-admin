## Context

Remote physical-device development does not need a brand-new transport protocol. The reliable architecture is simpler:

- Keep reachability in SSH.
- Keep device control in the native tool (`adb`, `flutter`, `ideviceinstaller`).
- Put orchestration and validation in one supervised admin plane.

That model works across both Tailscale and Cloudflare because the app only needs a stable SSH target. It also keeps the security boundary where admins already understand it: SSH keys, host verification, and transport-specific access policy.

## Goals / Non-Goals

**Goals:**

- Give the user one entry point for Android live-build and iOS fallback workflows.
- Expose that entry point through a minimal admin dashboard instead of a heavy frontend stack.
- Default to preview mode for mutating operations.
- Preserve run transcripts across process restarts.
- Allow lightweight protection when the dashboard is reachable over a private network.
- Keep command planning pure so the dangerous bits are reviewable and testable.
- Support both Tailscale and Cloudflare-style transport through SSH aliases.
- Keep the dashboard safe by binding to localhost by default and letting Tailscale Serve expose it privately.
- Keep the Mac reachable after logout or shell exit through a user `launchd` agent.
- Keep iOS error output readable enough to act on remotely.

**Non-Goals:**

- Building a custom ADB relay daemon.
- Replacing Xcode, Flutter, ADB, or `ideviceinstaller`.
- Solving remote iOS hot reload over arbitrary networks in v1.
- Baking Cloudflare or Tailscale APIs directly into the tool.

## Decisions

### 1. Use Elixir for the first implementation

Elixir gives the shortest path to a reliable admin dashboard because OTP supervision, background jobs, and server-rendered HTML all come built into the model. Rust plus `iced` would spend materially more code on the shell before solving orchestration.

### 2. Keep transport abstracted behind SSH aliases

The tool accepts `sshTarget` strings rather than IP-specific logic. This keeps Tailscale and Cloudflare in SSH config, not in application code.

### 3. Separate planning from execution

Every mutating command path is rendered first as an explicit plan. The dashboard only starts a supervised execution job when the user presses execute.

### 4. Persist operator history to disk

Recent runs live in a small file-backed store. That gives the operator a stable ledger of previews and executions without introducing a database.

### 5. Use optional HTTP basic auth instead of a full identity layer

The first deployment target is a private network. Optional HTTP basic auth is enough to harden that exposure without adding user tables, sessions, or another service.

### 6. Treat Android live-build as the primary success path

Android can provide a genuinely live remote-device loop via wireless debugging plus remote `flutter run`. That is the honest first-class path.

### 7. Treat iOS as build-and-install fallback

The CLI supports iOS artifact build, copy, and install because that is the reliable path under travel conditions without depending on fragile USB-over-IP tooling.

### 8. Prefer localhost plus Tailscale Serve over binding the dashboard broadly

The dashboard is safer when it listens on `127.0.0.1` and Tailscale Serve terminates the HTTPS edge for tailnet users. That follows Tailscale's own guidance for identity-header-backed services and avoids exposing the app on the LAN by accident.

### 9. Treat service persistence as part of the product, not terminal trivia

If the operator has to keep one shell open forever, the tool is not reliable enough for travel. A tiny `launchd` install path is the right amount of operational machinery for the Mac-hosted builder model.

## Risks / Trade-offs

- [Elixir runtime adds BEAM as a dependency] -> Accepted because the dashboard and supervision model are the main value of the tool.
- [Persisting output to a file store is less scalable than a database] -> Accepted because the single-operator workflow does not justify more infrastructure.
- [ADB pairing is still out of scope] -> The tool assumes the phone is already paired and focuses on connect/run/log workflows.
- [iOS install depends on external tools] -> `doctor` checks the presence of `ideviceinstaller` on the installer host.
- [Readable iOS logs depend on extra tooling] -> `doctor` checks `xcbeautify` only when the config requests it.

## Migration Plan

1. Define spec coverage for remote orchestration.
2. Build the Elixir app and pure command planner.
3. Add preview and supervised execution modes.
4. Add a durable run ledger and safer dashboard access.
5. Add tests for planning, persistence, and command execution.
6. Validate the app with `mix test` and `openspec validate`.
