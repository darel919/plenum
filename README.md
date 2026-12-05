# Plenum

Plenum controls supported devices from a macOS app and a static web console. Everything runs on your
machine. The only request the macOS app makes to GitHub on its own is the update check at launch. You can turn it
off in the menu.

- **macOS** (`apps/macos/`): AppKit window app with a background agent, Swift 6, macOS 26 or later.
- **Web** (`apps/web/`): Nuxt 4 static site. Device access uses Web Serial, so use Chrome, Edge or Brave on a desktop.
- **Devices** (`DeviceProfiles/`): one folder per device, with its manifest, protocol notes and status.
  [DeviceProfiles/README.md](DeviceProfiles/README.md) lists the devices and explains how to add one.

Project status: [docs/implementation-status.md](docs/implementation-status.md).
Contributing: [CONTRIBUTING.md](CONTRIBUTING.md). Working with AI agents: [AGENTS.md](AGENTS.md).

## macOS

Pair Bluetooth devices in System Settings first. Choose your earbuds in the window. The app remembers them by
Bluetooth address, not by name.

```sh
cd apps/macos
swift test
cd ../..
scripts/bundle-macos.sh      # writes apps/macos/build/Plenum.app and the release archive
open apps/macos/build/Plenum.app
```

Opening Plenum shows the controls. Closing the window quits it, and the background agent keeps the earbud link. The
main menu has reconnect, the hex console, update checks, and About. Quit any other app that controls the same device
before you connect it here.

## Releases and updates

Each push to `main` publishes a GitHub release. The release name is `v<VERSION>-<YYYYMMDD>-<commit>`, for example
`v0.1.0-20261205-5a3130cf`. The version comes from the `VERSION` file. The commit part is the first eight hex digits
of the commit the app was built from. Each release has a `Plenum-<tag>.zip` archive and a matching `.sha256` file.

The app compares its commit with the latest release. It checks at launch, and Check for Updates in the menu runs a
check on demand. An update downloads the archive, checks its SHA-256, confirms it is the same release, then replaces
the app and reopens it. A matching checksum shows that the download is intact. It does not show who built it. The app
is ad-hoc signed and not notarized.

## Web

```sh
cd apps/web
npm install
npm test
npm run typecheck
npm run generate      # static site in .output/public
```

Serve `.output/public` from any static host or a local file server. The footer links to the repository. Set
`NUXT_PUBLIC_SOURCE_URL` to point it at a fork (AGPL-3.0 section 13).

## Repository layout

```
DeviceProfiles/                 per-device folders: manifest, spec and test vectors, protocol notes, status
apps/macos/Sources/PlenumCore/  device-independent Swift: driver protocol, manifests, audio math, updates
apps/macos/DeviceProfiles/      Swift code for each device
apps/macos/App/                 window app, and the headless agent in App/Agent: controllers, Bluetooth, audio, updates
apps/macos/Tests/               one test target per module
apps/web/app/core/              the protocol in TypeScript, reading DeviceProfiles/
apps/web/app/components/        console panels
tools/                          reference generators for device test vectors
scripts/                        bundle-macos.sh builds the app and the release archive
docs/                           project-wide docs: implementation status
VERSION                         the app version that release tags use
```

## Licence

AGPL-3.0-only. See [LICENSE](LICENSE). Contributions need the agreement in [CLA.md](CLA.md).
