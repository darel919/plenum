# EarFun Studio Control

Controls the EarFun Air Pro 4i (`TW230`) from a macOS menu bar app and a static web console.
Everything runs on your machine. No server, no account, no telemetry.

- **macOS** (`macos/`): AppKit menu bar app, Swift 6, macOS 26+.
- **Web** (`web/`): Nuxt 4 static SPA with Web Serial. Use Chrome, Edge or Brave on a desktop.
- **Protocol** (`protocol/`): the canonical command table shared by both clients.

Status and gaps: [`docs/implementation-status.md`](docs/implementation-status.md).
Protocol and deviations from the PRD: [`docs/protocol.md`](docs/protocol.md).

## macOS

Pair the earbuds in System Settings first. The app finds them by name.

```sh
cd macos
swift test                     # protocol, device logic, audio and session tests
../scripts/bundle-macos.sh     # builds macos/build/EarFun Studio Control.app
open "build/EarFun Studio Control.app"
```

Option-Shift-E opens the controls. The menu bar icon's right-click menu has reconnect, the hex console
and About. Keep only one app connected to the earbuds at a time.

## Web

```sh
cd web
npm install
npm test                       # protocol, device logic, audio and session tests
npx nuxi typecheck
npm run generate               # static site in .output/public
```

Serve `.output/public` from any static host or a local file server. Set `NUXT_PUBLIC_SOURCE_URL` to the
repository URL before you publish, so the footer link appears (AGPL-3.0 section 13).

## Repository layout

```
protocol/            canonical command table and golden test vectors
tools/               reference encoder that generates the vectors
macos/Sources/EarFunCore/        protocol, device state, safety policy, session, audio math
macos/Sources/EarFunStudioControl/  AppKit UI, IOBluetooth, CoreAudio, NSWorkspace
web/app/core/        the same protocol in TypeScript, reading protocol/earfun-tw230.json
web/app/components/  console panels
docs/                protocol notes and implementation status
```

## Licence

AGPL-3.0-only. See [LICENSE](LICENSE). Contributions need the agreement in [CLA.md](CLA.md).
