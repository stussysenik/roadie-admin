## Context

Roadie Admin is a spec-driven Elixir control plane for remote physical-device development. The first implementation target is a minimal supervised dashboard that plans and executes:

- Android wireless ADB connection on a remote builder over SSH
- Remote `flutter run` sessions against the connected Android device
- iOS build-on-builder and install-on-road-machine fallback flows

Constraints:

- Do not pretend there is a new internet-safe ADB protocol to invent.
- Keep transport outside the app and inside SSH aliases so Tailscale and Cloudflare both work.
- Default mutating workflows to preview mode.
- Keep planning logic pure and testable.
