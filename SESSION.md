# Session

- Intent: build a minimal reliable remote-device control plane with an admin dashboard.
- Rejected path: Rust plus `iced` for v1 because it adds a native shell before solving orchestration.
- Chosen path: Elixir with OTP supervision, a tiny Plug/Bandit dashboard, and pure SSH/ADB/iOS command planning.
