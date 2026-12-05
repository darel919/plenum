# PRD implementation status

Read this with the PRD. "Built" means the code exists and has been compiled or tested here.
"Hardware" means it has not been run against an earbud, so it is unverified.

## What was run

| Check | Command | Result |
| --- | --- | --- |
| Swift core, app build | `swift build` in `macos/` | Passes, no warnings |
| Swift tests | `swift test` in `macos/` | 65 tests in 12 suites pass |
| Release bundle | `scripts/bundle-macos.sh` | Builds and ad-hoc signs `EarFun Studio Control.app` |
| App launch | run the built binary for 4 s | Stays up, no crash |
| Web tests | `npx vitest run` in `web/` | 54 tests pass |
| Web typecheck | `npx nuxi typecheck` | 0 errors |
| Web static build | `npx nuxi generate` | Builds `.output/public`, service worker precaches 20 files |

Not run: the earbuds themselves, a Bluetooth link, a browser UI session, VoiceOver, and the Android,
iOS and Chrome OS paths. Anything that needs them is marked Hardware below.

## Milestone status

| Milestone | Built | Not built or unverified |
| --- | --- | --- |
| 1. Governance and protocol | LICENSE, SPDX headers, codec in Swift and TS, golden vectors, spec JSON | HCI snoop capture (needs the earbuds and an Android phone). Protocol taken from external protocol reference instead (see docs/protocol.md) |
| 2. macOS core and HUD | Status item, popover with glass shell, battery rings, noise capsule with spring pill, bento tiles, EQ and touch drawers, popover that detaches into a window, About panel, hot key Option-Shift-E | Cold render time, 120 Hz, VoiceOver audit, Light/Dark and Reduce Transparency checks (Hardware) |
| 3. Spatial and voice | Aggregate device creation, USB-C LDAC switch on 88.2 kHz+, hybrid desk mic, earbuds input rate (wide vs narrow) | Forcing 16 kHz mSBC (no public API). Voice Isolation hookup. Verifying 5.1 HRTF rendering (Hardware) |
| 4. Web console | Nuxt 4 static SPA with Pinia, Nuxt UI v3, PWA, Web Serial transport, mic meter, EQ editor with AutoEQ paste, gesture mapper, hex console | Web Bluetooth GATT (no service UUID is documented). Android and iOS control (Web Serial is not on those platforms). Offline PWA audit and NVRAM checks on Android (Hardware) |
| 5. Context and safe explorer | Profiles by frontmost app with editable app lists, panic revert with baseline, read-only prober, battery log with discharge rate | Primary-mic drain tracking (no role opcode for this model). Verified profile transitions (Hardware) |

## Functional requirements

| ID | Status | Note |
| --- | --- | --- |
| FR-01 Telemetry | Built | L/R/case battery, firmware, codec. The 1.5 s target is unmeasured |
| FR-02 Noise modes | Built | Off, Ambient (standard or natural), ANC (standard, balanced, wind, adaptive) |
| FR-03 Game and 3D | Partial | Game mode built. 3D Theater not offered by this model's evidence |
| FR-04 LDAC / multipoint | Built | Flipper: LDAC turns off conflicting modes first |
| FR-05 Mic quality | Partial | Hybrid desk mic and a live meter on both clients. 16 kHz mSBC enforcement and 6-mic ENC/sidetone not possible or not offered |
| FR-06 Liquid Glass HUD | Built | `NSGlassEffectView` shell, continuous corners, spring pill, haptic detent at 0 dB, detachable popover. Visual check is Hardware |
| FR-07 5.1 aggregate | Built, Hardware | Aggregate device with drift compensation. Whether macOS then applies HRTF is unverified |
| FR-08 10-band EQ and AutoEQ | Built | ±6 dB steps (not ±10). 80 ms write debounce on macOS. JSON via paste or file; no URL fetch |
| FR-09 Touch and lock | Built | Per-earbud touch off. Play/Pause guard. No `0x0335` lock |
| FR-10 Power and safety | Built | Voice prompt, volume limit, auto power-off, confirmed power off, find |
| FR-11 Context rules | Built | macOS only. Four starting profiles from PRD §4.4, with app lists you can edit in Device (press Return). Cinema omits 3D; Focus omits the custom AutoEQ curve |
| FR-12 Prober and console | Partial | Read-all, log, baseline, panic revert. No probing of unmapped registers, by design |
| FR-13 AGPL and attribution | Built | LICENSE, headers, About panel, web footer. Source link needs your repo URL |

## Blocked items, and why

| Item | Blocker |
| --- | --- |
| Hardware exit gates (connection, NVRAM persistence, latency, 120 Hz, VoiceOver, offline PWA, Android NVRAM writes) | Need the earbuds, an Android phone and a human reviewer. Not available here |
| BLE `0x5A70` battery from adverts | The advert layout is unknown. The hex console's Watch Adverts shows raw payloads so the layout can be read off a capture |
| Web Bluetooth GATT, Android and iOS control | No GATT UUIDs are documented for this model. Web Serial is not available on Android or iOS |
| Forced 16 kHz mSBC, Voice Isolation hookup | No public macOS API forces the codec. Voice Isolation is a system setting |
| PRD `FF 04` framing on the device | The §2.1 codec is built and tested in both clients (`PRDFrame`, `prd-frame.ts`), but the device path uses the `EF` frame, because the evidence for this model is `EF`. The PRD codec is unverified against hardware |

## Layout changes from the PRD

- **Bento grid (PRD §3.1).** Game Mode, LDAC Hi-Res, Two Devices and Find Earbuds. The PRD's 5.1 Spatial tile is
  dropped because this model has no spatial audio. Studio Mic moved to the Device section as hybrid desk mic.
- **Web console (PRD §5.1).** The file tree differs: panels are `components/` (one per PRD name, plus `DeviceSettingsPanel`),
  and core logic is under `app/core/`, not as composables. The PRD's composables for the prober, AutoEQ and the mic meter exist.
- **Packaging.** macOS builds with SwiftPM and `scripts/bundle-macos.sh`, not an Xcode project.

## Open items that need you

1. **Repository URL.** Set `EFSourceURL` in `macos/Support/Info.plist` and `NUXT_PUBLIC_SOURCE_URL` for the
   web build. Without them, the About panel and footer show no source link (AGPL section 13).
2. **Copyright holder.** Headers say `darel919`, from your git config. Change it if you want another name.
3. **CLA.md.** It is a draft of the PRD's terms, not reviewed by a lawyer.
4. **Hardware checks.** The list at the end of docs/protocol.md. The most important one is the flat-EQ
   master gain.
