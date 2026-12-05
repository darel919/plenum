# Project status

This page covers the project as a whole. Device status lives in each device's folder.
[DeviceProfiles/README.md](../DeviceProfiles/README.md) lists the devices and links to their status files.

"Built" means the code exists and was compiled or tested in this repository. "Unverified" means it has not run where
it will be used, such as GitHub Actions or a published release.

## Releases and updates

| Area | Status | Notes |
| --- | --- | --- |
| Release on push to `main` | Built, unverified on GitHub | The `release` job in `.github/workflows/ci.yml` parses as YAML. It has not run on GitHub, so the `macos-26` runner and the cache steps are unverified |
| Archive and checksum | Built, checked locally | `scripts/bundle-macos.sh` writes `Plenum-<tag>.zip`, its `.sha256`, and `release-tag.txt` |
| Update check | Built, unverified end to end | Runs at launch and from the menu. The live feed returns 404 until a release exists, so the success path has not run |
| Install and relaunch | Built, unverified end to end | Downloads, checks the checksum, unpacks, checks the package, then a helper swaps the bundle after the app quits. Needs a published release to run |
| Code signing | Ad-hoc only | Developer ID signing and notarization need an Apple Developer account |

## Checks run

| Check | Command | Result |
| --- | --- | --- |
| Strict lint | `xcrun swift-format lint --strict --recursive App DeviceProfiles Sources Tests Package.swift` in `apps/macos/` | Exit 0 |
| Build with tests | `swift build --build-tests` in `apps/macos/` | Exit 0 |
| Swift tests | `swift test` in `apps/macos/` | Exit 0. No failing tests |
| Web tests | `npx vitest run` in `apps/web/` | 83 of 83 pass in 9 files |
| Web typecheck | `npm run typecheck` in `apps/web/` | Exit 0 |
| Release bundle | `scripts/bundle-macos.sh` | Exit 0. Built `v0.1.0-20261205-5a3130cf` |
| Archive checksum | `shasum -a 256 -c` on the `.sha256` file | OK |
| Unpacked archive | `ditto -x -k`, then read `PlenumCommit` and run `codesign --verify --strict` | Commit `5a3130cf`, signature valid |
| Live release feed | GET `releases/latest` for the update repository | HTTP 404. No release exists yet |
| Idle run | Launch the bundled app, sample 5 s later | 78 MB resident, 0.0% CPU, 0 open sockets. Footprint not measured this time |
| Idle agent | `footprint -p` on the agent pid, with the window connected | 4097 KB footprint, one listening socket plus the window's connection, no Dock or menu bar icon. The earbud link is down, so the audio listeners are off |
| Window closed | Close the window, check processes | Window views are released and the app remains running; Command-Q quits it. This behavior needs a new live measurement |

| Hybrid desk mic | Expand Device, check "Hybrid desk mic", then `system_profiler SPAudioDataType` for "Default Input Device" | Default input moves to MacBook Air Microphone and back to the earbuds on uncheck. Passes after the `AudioDevices.scalar` fix |
| Smart call switching and LDAC auto | Needs the earbuds connected | EF reads now return data on the earbuds' RFCOMM channel 1, so battery and settings populate. Smart call switching is still untested on hardware, because ffmpeg lacks microphone permission. Before the `scalar` fix, their CoreAudio transport read was nil, so they could never have acted |
| CI workflow | Ruby YAML parse of `ci.yml` | Parses. Jobs: `lint`, `test`, `release` |
| Web `generate`, tests, typecheck | `npm run generate`, `npx vitest run`, `npm run typecheck` in `apps/web/` | Exit 0. 83 of 83 tests pass. Precache has 20 entries |

When an earbud session is connected, a separate menu bar process provides quick controls. Its live lifecycle and
resource use still need verification. Nest discovery remains available while the window is open.

The login job is a plain LaunchAgent. ServiceManagement registration was dropped because launchd kept a launch
constraint tied to the old build's code hash (`EX_CONFIG` 78, `needs LWCR update`) and rejected every rebuild. The
plain job runs from the app's own executable, so it does not depend on a stable signature.

## Web console

| Area | Status | Notes |
| --- | --- | --- |
| Offline app shell | Built, unverified in a browser | `@vite-pwa/nuxt` precaches the page and its `_nuxt` assets. Device traffic never goes through the service worker |
| Bundle size | Accepted miss | `nuxt generate` output is 163.5 KiB gzipped, against the PRD target of 75 KB. The project owner accepted this for the current release. The cause has not been measured |

## PRD audit (project-wide items)

Device items are tracked in each device's `STATUS.md`. This table covers the items that span devices.

| PRD item | Status | Notes |
| --- | --- | --- |
| FR-01 Capability and quirks engine | Built | `DeviceCapabilityManifest` in Swift (`PlenumCore`) and TypeScript (`core/device/manifest.ts`). The 120 ms switch time is unmeasured |
| FR-08 Liquid Glass UI | Built, visual checks open | Materials and spring pill are in the macOS client. VoiceOver, Light/Dark and Reduce Transparency checks need people and a display |
| FR-13 AGPL and CLA governance | Built | `LICENSE` and `CLA.md` are present. The macOS About panel and the web footer link to the source |
| Window footprint under 18 MB | Not met, accepted by the owner | The window app measured 61 MB once. The agent is 2.9 to 4.1 MB idle |
| Cold launch under 50 ms, 120 Hz | Unmeasured | Needs a timed run on the Mac |
| Global shortcut summoning (Milestone 4) | Removed by owner decision | The hot key went with the windowed migration. Not rebuilt |
| App-aware rules (FR-11, FR-12) | Built, window only | Owner decision: rules run while the window is open, so the idle agent keeps its footprint |
| Agent starts at login | Built, launchd verified, reboot check open | `LoginAgentItem` writes `~/Library/LaunchAgents/com.darel919.plenum.agent.plist` and loads it with launchctl. Launchd started the agent on a kickstart, with a plain ad-hoc build. The menu item Start Agent at Login turns it off and removes the plist. A reboot has not been tested |

## Decisions

1. Tag suffix: resolved. The tag uses the first eight hex digits of the commit, such as `5a3130cf`. The example in the
   request, `77hsgyuq`, cannot come from git because it is not hex. The example also used version 0.0.1, while
   `VERSION` says 0.1.0.
2. Update check on by default: resolved. Each launch makes one request to GitHub. That conflicts with the project's
   zero-external-calls goal, and the project owner chose the default knowing this. The menu turns it off.
3. Signing: open. The checksum shows the download is intact, not who built it. Developer ID signing and notarization
   need an Apple Developer account.
4. Uncommitted work: open. A local bundle reads the working tree, but its tag uses HEAD, so a local archive can contain
   changes that its tag does not describe. CI builds a clean checkout, so a published release matches its commit.
5. Device protocol gaps: waiting on evidence. The owner will send an HCI snoop capture for one device. Until it
   is reviewed, the gaps listed in that device's `STATUS.md` stay unbuilt. Gaps with no public protocol stay open.
