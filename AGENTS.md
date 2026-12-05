# Agent guide

Read this before changing code. [CONTRIBUTING.md](CONTRIBUTING.md) covers setup, checks, and releases.
[DeviceProfiles/README.md](DeviceProfiles/README.md) covers adding a device.

## What this repo is

Plenum controls supported devices from two clients: a macOS app (a background agent and a window) and a static web console. Both read the
same device data from `DeviceProfiles/`.

## Layout

```
DeviceProfiles/<Device>/          Shared device data and docs: manifest.json, optional spec.json and test-vectors.json,
                                  protocol notes, STATUS.md
apps/macos/
  Sources/PlenumCore/             Device-independent code. It must not name a device
  DeviceProfiles/<Device>/        Swift code for one device
  App/                            Window app with a Dock icon, plus App/Agent: the headless earbud agent (`Plenum --agent`)
  Tests/                          One test target per module. TestSupport loads the repo-root JSON
  Support/Info.plist              Bundle metadata, including the update repository
apps/web/app/                     Nuxt 4 pages, components, composables and stores; core/ holds the protocol and device code
apps/web/tests/                   Vitest specs
docs/                             Project-wide status only
scripts/bundle-macos.sh           Release build into apps/macos/build/
tools/                            Reference generators for device test vectors
VERSION                           The app version. Release tags use it
```

## Ownership

- Device facts (IDs, opcodes, value maps, manifests) belong in `DeviceProfiles/<Device>/`. Do not restate them in
  code. Where Swift or TypeScript needs a constant, read the JSON, or add a drift test against it.
- Swift and TypeScript cannot share code, so only data is shared.
- Device-specific behaviour goes in `apps/macos/DeviceProfiles/<Device>/`, never in `Sources/PlenumCore`.
- Group code under `App/` by feature. Keep transport, domain decisions, and side effects in separate files.
- Do not create a second copy of device data, and do not reintroduce a `protocol/` folder.

## Documentation

- Project-wide docs go in `docs/` and the top-level files. They never describe one device.
- Device docs go in `DeviceProfiles/<Device>/`: setup, protocol, captures, and status. Link to them from `docs/`
  rather than copying them.
- Update the docs when behaviour or a protocol changes.
- Private notes go in `docs/agents/`, which git ignores.

## Idle behaviour is a requirement

With no supported device connected, the agent scans for Fast Pair advertisements so it can offer to connect nearby
earbuds. It must not poll, run timers, or open device sockets while idle.

- The window and its views are built when the window opens and released when it closes. Closing the window keeps
  the app running; Command-Q quits the window app and dismisses the menu bar interface.
- The agent (`Plenum --agent`) runs without AppKit, a Dock icon or a menu bar icon. It holds the earbud link and
  listens on one local socket, `~/Library/Application Support/Plenum/agent.sock`, so a window can reach it. The agent
  must run while the window is closed because the earbud link lives there, so that socket is the one open socket
  while idle. Measured idle: about 4 MB footprint, one listening socket, no timers.
- When an earbud session connects, the agent starts a separate menu bar process for quick controls and stops it
  when the session disconnects. The observer uses connection events and does not poll while idle.
- The agent also starts at login through a plain launchd job. `App/App/LoginAgentItem.swift` writes
  `~/Library/LaunchAgents/com.darel919.plenum.agent.plist` and loads it with launchctl. The earbud link has to be up
  before any window opens, so the agent cannot wait for the window. The menu item Start Agent at Login turns it off
  and removes the plist. Under launchd, while connected to the earbuds, it measured 5.4 MB footprint with one listening
  socket. The idle figure under this job is not measured yet.
- A device link starts on a connection event, not on a timer. Speaker discovery and Bluetooth output observation run
  only while the window is open.
- Fast Pair scanning runs while disconnected and stops when the selected earbuds connect. It uses Bluetooth
  callbacks and does not open a device connection until the user chooses Connect.
- A disconnected isolated agent with Fast Pair scanning measured 4,305 KB footprint, 0.0% CPU at the sample, and
  one local listening socket. This was a single sample on December 5, 2026, not a battery-life measurement.
- The update check runs once at launch when the user has it on, and on demand from the menu. It never polls.
- Before adding a timer, a loop, or a long-lived observer, explain why it must run while idle. Then measure the cost:
  footprint, CPU, and open sockets.

## Releases and updates

- A push to `main` publishes a release from the `release` job in `.github/workflows/ci.yml`. Tags are
  `v<VERSION>-<YYYYMMDD>-<commit>`, where the commit part is eight hex digits.
- Set the version in `VERSION`. `scripts/bundle-macos.sh` writes it into the app.
- The update check matches builds by commit. The tag rules live in `apps/macos/Sources/PlenumCore/Update/`. Change the
  tag format there and in `scripts/bundle-macos.sh` together.

## Known limits

Limits belong to each device. Read the device's `STATUS.md` before you spend time on a gap, and do not reopen a limit
listed there without new evidence. Hardware checks need the device. Say they are unverified rather than claiming they
pass.

## Rules

- Start every new source file (`.swift`, `.ts`, `.vue`, `.py`, `.sh`, `.yml`) with these two lines:
  `// Copyright (C) 2026 darel919. All rights reserved.` and `// SPDX-License-Identifier: AGPL-3.0-only`.
- No suppression directives. Fix the code instead. Do not add `@ts-expect-error`, `@ts-ignore`, `eslint-disable`,
  `# noqa`, or `swift-format-ignore`. For a necessary type assertion, add the `SAFETY:` comment the linter asks for.
- Comments explain why, not what: invariants, protocol quirks, ordering, and workarounds.
- Keep functions around 40 lines and files near 300. Review a file at 400 lines, and split it before 500.
- Tests check behaviour and failure modes. Do not write tests that only restate the implementation.
- Do not commit, push, merge, rebase, or switch branches unless the user asks.
- Preserve changes you did not make. Never revert, reset, clean, or stash someone else's work.
- Run the smallest relevant check first. Report failures with their output.

## Verification

Run the checks listed in [CONTRIBUTING.md](CONTRIBUTING.md). Lint with `--strict` must exit 0 before you hand work back.
