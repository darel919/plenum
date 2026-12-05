# EarFun Air Pro 4i (TW230) status

Protocol details and the evidence behind each command are in [PROTOCOL.md](PROTOCOL.md). This file tracks what is
built and verified for this device. "Built" means it exists and was compiled or tested here. "Hardware" means it has
not run against the earbuds, so it is unverified.

Not run here: the earbuds themselves, a Bluetooth link, VoiceOver, and the Android and iOS paths.

## Milestones

| Milestone | Built | Not built or unverified |
| --- | --- | --- |
| 1. Protocol | `EF` frame codec, golden vectors, spec JSON, protocol notes and live device reads (see PROTOCOL.md) | HCI snoop capture from the earbuds (requested, not received) |
| 2. macOS client | Popover with glass shell, battery rings, noise capsule with spring pill, bento tiles, EQ and touch drawers, detachable popover | Cold render time, 120 Hz, VoiceOver audit, Light/Dark and Reduce Transparency checks (Hardware) |
| 3. Spatial and voice | Aggregate device creation, USB-C LDAC switch on 88.2 kHz and above, hybrid desk mic, smart call and music mic switching, earbuds input rate | Forcing 16 kHz mSBC (no public API). Voice Isolation hookup. Verifying 5.1 HRTF rendering (Hardware) |
| 4. Web console | Web Serial transport, mic meter, EQ editor with AutoEQ paste or https link, gesture mapper, hex console | Web Bluetooth GATT (no service UUID is documented). Android and iOS control (Web Serial is not on those platforms). NVRAM checks on Android (Hardware) |
| 5. Context and safe explorer | Profiles by frontmost app with editable app lists, panic revert with baseline, read-only prober, battery log with discharge rate | Primary-mic drain tracking (no role opcode for this model). Verified profile transitions (Hardware) |

## Requirements

The IDs below come from the earlier EarFun pass.

| ID | Status | Note |
| --- | --- | --- |
| FR-01 Telemetry | Built | L/R/case battery, firmware, codec. The 1.5 s target is unmeasured |
| FR-02 Noise modes | Built | Off, Ambient (standard or natural), ANC (standard, balanced, wind, adaptive) |
| FR-03 Game and 3D | Partial | Game mode built. 3D Theater not offered by this model's evidence (decision 4) |
| FR-04 LDAC / multipoint | Built | LDAC turns off conflicting modes first |
| FR-05 Mic quality | Partial | Hybrid desk mic, call and music mic switching (macOS only), and a live meter on both clients. 16 kHz mSBC enforcement and 6-mic ENC/sidetone not possible or not offered |
| FR-06 Liquid Glass HUD | Built | `NSGlassEffectView` shell, continuous corners, spring pill, haptic detent at 0 dB, detachable popover. Visual check is Hardware |
| FR-07 5.1 aggregate | Built, Hardware | Aggregate device with drift compensation. Whether macOS then applies HRTF is unverified |
| FR-08 10-band EQ and AutoEQ | Built | ±6 dB steps (not ±10). 80 ms write debounce on macOS. JSON via paste, file, or https link (1 MB limit) on both clients. macOS saves, imports and exports named profiles (EqualizerAPO text) and ships five presets. The EQ cannot be read back (decision 1) |
| FR-09 Touch and lock | Built | Per-earbud touch off. Play/Pause guard. No `0x0335` lock (decision 3) |
| FR-10 Power and safety | Built | Voice prompt, volume limit, auto power-off, confirmed power off, find |
| FR-11 Context rules | Built | macOS only. Four starting profiles from PRD §4.4, with app lists you can edit in Device (press Return). Cinema omits 3D; Focus omits the custom AutoEQ curve |
| FR-12 Prober and console | Partial | Read-all, log, baseline, panic revert. No probing of unmapped registers (decision 2) |

## Blocked items

| Item | Blocker |
| --- | --- |
| BLE `0x5A70` battery from adverts | The advert layout is unknown. The hex console's Watch Adverts shows raw payloads so the layout can be read off a capture |
| Fast Pair case indications | The agent scans while disconnected and offers pairing through macOS notifications for the observed model ID. Battery indications are anonymous, so the offer for a selected paired device is tentative. Notifications require permission in System Settings |
| Web Bluetooth GATT, Android and iOS control | No GATT UUIDs are documented for this model. Web Serial is not available on Android or iOS |
| Forced 16 kHz mSBC, Voice Isolation hookup | No public macOS API forces the codec. Voice Isolation is a system setting |
| PRD `FF 04` framing on the device | The PRD codec is built and tested in both clients (`PRDFrame`, `prd-frame.ts`), but the device path uses the `EF` frame, because the evidence for this model is `EF`. The PRD codec is unverified against hardware |
| 3D Theater, 6-mic ENC, call sidetone | No verified opcode in the evidence (see PROTOCOL.md deviations) |

## Layout changes from the PRD

- **Bento grid (PRD §3.1).** Game Mode, LDAC Hi-Res, Two Devices and Find Earbuds. The PRD's 5.1 Spatial tile is
  dropped because this model has no spatial audio. Studio Mic moved to the Device section as hybrid desk mic.

## Decisions

1. **EQ read-back not possible.** PROTOCOL.md says the EQ cannot be read back, and no read opcode is documented.
   The app saves, imports and exports curves as files, and keeps the last curve it sent.
2. **Bounded opcode exploration not built.** PRD §6.3 and FR-12 ask for it. No read format is verified for unmapped
   opcodes, so the earbuds could receive a write they were not meant to get. Adding opcodes to the allowlist needs
   evidence first.
3. **Touch lock (`0x0335`) not built.** PROTOCOL.md deviation 3: the PRD's value is not in the evidence, so the
   app does not send it.
4. **Smart call and music mic switching is built on macOS.** While an app uses an input, the Mac moves to the earbud
   mic. The built-in mic is restored when it stops. The hybrid desk mic overrides it. Calls are wideband only if
   macOS negotiates mSBC, which cannot be checked or forced here.

## Hardware checks (not run)

- The "Verify on hardware" list at the end of PROTOCOL.md. The most important is the flat-EQ master gain.
- HCI snoop capture from the vendor app (requested). Check it for the touch lock write (decision 3), any EQ read
  opcode (decision 1), and the advert payload for the battery item in Blocked items. Nothing from it enters the
  allowlist until it is reviewed against this file.

## Connection display

The macOS window hides earbud controls and battery readings when the earbud session is disconnected, connecting,
or failed. It keeps the connection status and device-selection controls available.

## Mac capture (this Mac, earbuds connected)

With both earbuds in the case, an on-demand Core Bluetooth capture observed Fast Pair battery indication types
`0x33` and `0x34` during an open/close test. The broadcasts contained battery levels but no device name. Core
Bluetooth identifiers changed, so these packets cannot yet be associated reliably with the selected earbuds.
In pairing mode, a subsequent capture showed Fast Pair model ID `A7B54E` alongside the name EarFun Air Pro 4i.
The isolated agent showed an automatic alert in pairing mode, and its Bluetooth Settings action opened Settings.
An explicit reconnect attempt while the earbuds were in the case returned Bluetooth status `10`. A second attempt
after they were removed did not produce a confirmed Plenum session. Pairing a previously unpaired device also remains
unverified.

A 30 s PacketLogger capture, run as root with the earbuds connected and no app talking to them, recorded the audio
link: an A2DP stream (AAC, payload not logged), and the connection setup, which notes an mSBC codec. It recorded no
RFCOMM traffic, because Plenum was not connected. It does not show the vendor app's traffic, so it cannot settle
decisions 1 or 3. Those need a capture from the phone that runs the vendor app.

The earbuds advertise two SPP service records, on RFCOMM channel 5 and channel 1. Channel 5 answers only with RFCOMM
credits. Channel 1 answers the EF frames: a firmware read returns `TW230_20251016_v0.6.0`, and battery, codec and
settings reads all return values. The app uses channel 1 (`TW230Model.serialChannelID`). Before that, it took the
first SPP record, so every read timed out. Verified on December 5 with the Hex Console against the earbuds.
