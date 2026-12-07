# Device profiles

Each folder here describes one device: its shared data, its protocol notes, and its status. Both clients read the
data in this folder, so a device is added here once and then wired into each client. Project-wide docs stay in
`docs/`. Anything about a specific device goes in its folder.

## Supported devices

| Device | Folder | Transport | Docs |
| --- | --- | --- | --- |
| EarFun Air Pro 4i (TW230) | `EarFunAirPro4i/` | Bluetooth Classic (SPP) | [PROTOCOL.md](EarFunAirPro4i/PROTOCOL.md), [STATUS.md](EarFunAirPro4i/STATUS.md) |
| Google Nest Mini (2nd Gen) | `GoogleNestMini2/` | Wi-Fi, Google Cast | [CAST.md](GoogleNestMini2/CAST.md), [STATUS.md](GoogleNestMini2/STATUS.md) |

## What a device folder holds

| File | Purpose |
| --- | --- |
| `manifest.json` | The `DeviceCapabilityManifest`: identity, telemetry, controls, audio pipeline, and quirks. Both clients decode it |
| `spec.json`, `test-vectors.json` | Optional. Frame layout and golden bytes, when the protocol is documented well enough to test |
| `README.md` or `PROTOCOL.md` | Sources, transport, commands, deviations from the PRD, and what to verify on hardware |
| `STATUS.md` | What is built, what is verified, and the decisions for this device |

Code for the device lives in `apps/macos/DeviceProfiles/<Device>/` (Swift) and `apps/web/app/core/` (TypeScript).
Start from [`_template/`](_template/) for the docs.

## Adding a device

Ask the device owner for these inputs before you write any code:

1. Model code and marketing name, and the firmware version the owner has.
2. How the device connects: Bluetooth Classic or BLE, Wi-Fi, Cast, or something else. For Bluetooth, the name the
   device shows, and its service IDs if known.
3. A capture of the vendor app talking to the device. For Bluetooth, an HCI snoop log: on Android, enable
   "Bluetooth HCI snoop log" in Developer options; on macOS, use PacketLogger from Additional Tools for Xcode. For
   Wi-Fi, a packet capture of the traffic between the phone and the device.
4. What the vendor app does: each setting it changes, and what the device reports back.

Then:

1. Copy `_template/` to `<Device>/`. Fill in the sources table first, so every later fact has a citation.
2. Write `manifest.json`. Copy the field layout from an existing manifest in this folder.
3. Add `spec.json` and `test-vectors.json` when the protocol has frames that can be checked byte by byte. Generate the
   vectors with an independent encoder, not with the Swift or TypeScript code under test.
4. Swift: add `apps/macos/DeviceProfiles/<Device>/` with the profile and protocol code. Add a target and a test target
   in `apps/macos/Package.swift`, then add the manifest decode test that the existing device tests use.
5. App: in the same target, add `apps/macos/DeviceProfiles/<Device>/App/` with a public `DeviceModule` (the device's
   link and services, long-lived) and a `DevicePresentation` (what the window and popover read while they are open,
   plus its detail and quick-controls views). Add the target to the `Plenum` dependencies in `Package.swift`, then add
   the module to the list in `apps/macos/App/App/DeviceCatalog.swift`. That list is the only place the app names a
   device.
6. Web, when the web client talks to the device: add code under `apps/web/app/core/<device>/` and import the manifest in
   `apps/web/app/core/device/manifest.ts`.
7. Run the checks in [CONTRIBUTING.md](../CONTRIBUTING.md).

## Evidence rules

- Cite every command code, opcode, byte value, and service ID. The citation is a capture (file and frame), a published
  document, or a reference implementation (repository and path). Keep the license in mind: copy no GPL code.
- Mark each value as **Verified on hardware**, **From source**, or **Inferred**. Inferred values stay visible in the docs
  and in `STATUS.md` until a capture confirms them.
- Put only opcodes that have evidence into the allowlist: the `Opcode` enum for the Swift client and the matching table in
  the web client. Factory reset, rename, pairing, DFU, and OTA commands stay out, even when the vendor app sends them.
- Tests check the bytes an encoder produces. No test sends bytes to real hardware.
- When the PRD and the evidence disagree, follow the evidence, and record the difference as a deviation in the device
  docs.

## For an LLM helping a device owner

- Ask for the inputs above before proposing any command codes. Do not invent opcodes, payloads, or service IDs.
- Work from the capture. If the capture does not show a setting, say it is missing, and leave the setting out.
- Keep the device's facts in its folder. Do not add them to `docs/`, to `Sources/PlenumCore`, or to a shared file.
- Report what you could not verify in `STATUS.md`, and state the next capture that would settle it.
