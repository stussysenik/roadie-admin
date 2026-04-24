## 1. OpenSpec And Package Setup

- [x] 1.1 Initialize OpenSpec in the new workspace.
- [x] 1.2 Add project context and the first change proposal.
- [x] 1.3 Scaffold an Elixir application for the dashboard and tests.

## 2. Core CLI

- [x] 2.1 Add JSON config loading and validation.
- [x] 2.2 Add pure command planning for Android connect/logs/run.
- [x] 2.3 Add pure command planning for iOS build/install.
- [x] 2.4 Add a process runner with preview-by-default execution flow.
- [x] 2.5 Add a minimal web dashboard for preview and execute actions.
- [x] 2.6 Persist run history to disk and add run detail pages.
- [x] 2.7 Add optional dashboard protection with HTTP basic auth.
- [x] 2.8 Bind the dashboard to localhost by default and support readable iOS build pipelines.

## 3. Tooling And Templates

- [x] 3.1 Add example config, SSH config, and VS Code settings templates.
- [x] 3.2 Add a `repro.sh` validation script.
- [x] 3.3 Add package tests for command planning.
- [x] 3.4 Add tests for the durable run store and command runner.
- [x] 3.5 Add helper scripts for `launchd` install and Tailscale Serve exposure.

## 4. Validation

- [x] 4.1 Run `mix test`.
- [x] 4.2 Run `openspec validate --all --strict --no-interactive`.
- [x] 4.3 Run the local repro script.
- [x] 4.4 Re-run the validation suite after the always-on service and Tailscale access changes.
