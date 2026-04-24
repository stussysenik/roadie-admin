## ADDED Requirements

### Requirement: Android live-device workflows are remotely orchestrated through SSH
The repository SHALL provide an admin control plane that can plan and execute Android wireless ADB connect, log streaming, and remote `flutter run` flows through a configured SSH builder target.

#### Scenario: Developer previews an Android live run
- **WHEN** the developer previews the Android run workflow from the dashboard
- **THEN** the app stores and displays the remote `adb connect` and `flutter run` commands without mutating the remote machine

#### Scenario: Developer executes an Android live run
- **WHEN** the developer executes the Android run workflow from the dashboard
- **THEN** the app starts a supervised job that SSHes into the builder target and executes the planned `adb connect` plus `flutter run` flow

### Requirement: iOS fallback workflows support build and install handoff
The repository SHALL provide an admin control plane that can plan and execute iOS build and install fallback workflows across a builder host and an installer host.

#### Scenario: Developer previews an iOS install
- **WHEN** the developer previews the iOS install workflow
- **THEN** the app stores and displays the artifact copy and remote installer commands without transferring files

#### Scenario: Developer executes an iOS install
- **WHEN** the developer executes the iOS install workflow
- **THEN** the app copies the built artifact to the configured installer host and runs `ideviceinstaller` there

### Requirement: Mutating flows require explicit execution intent
The repository SHALL default mutating command paths to preview mode.

#### Scenario: Developer forgets the execution flag
- **WHEN** the developer previews a mutating workflow
- **THEN** the app shows the exact commands it would run and records that preview without making changes

### Requirement: Admin dashboard exposes preview and execute controls
The repository SHALL provide a small web dashboard that lists supported workflows and recent run records.

#### Scenario: Developer opens the dashboard
- **WHEN** the developer loads the dashboard in a browser
- **THEN** the app renders workflow controls and recent previews or executions without requiring a frontend build step

### Requirement: Run history survives process restarts
The repository SHALL persist recent workflow previews and executions to a file-backed store.

#### Scenario: Operator restarts the app
- **WHEN** the dashboard process restarts after a previous preview or execution
- **THEN** the recent run ledger and run detail pages remain available from the persisted store

### Requirement: Dashboard exposure can be protected without extra infrastructure
The repository SHALL support optional HTTP basic auth configured through environment variables.

#### Scenario: Operator enables basic auth
- **WHEN** the operator sets the configured username and password environment variables
- **THEN** the dashboard requires valid HTTP basic auth credentials before rendering workflow pages
