# <Device name> (<model code>)

Copy this folder to `DeviceProfiles/<Device>/` and replace the placeholders. Keep only facts you can cite.
See [`DeviceProfiles/README.md`](../README.md) for the steps and the evidence rules.

One paragraph: what the device is and how it connects (Bluetooth Classic, BLE, Wi-Fi, Cast, other).

## Sources and confidence

| Source | Used for | Confidence |
| --- | --- | --- |
| `<capture file name and frame range, or document URL, or repo path and line>` | `<what it proves>` | `<Verified on hardware, From source, or Inferred>` |

## Transport

How the app finds the device and opens the link: service IDs, ports, names, discovery records.

## Commands and frames

The frame layout, command codes, and value maps. Each row cites a source from the table above.

| Setting | Read | Write | Payload and values | Source |
| --- | --- | --- | --- | --- |
| `<setting>` | `<code>` | `<code>` | `<bytes and meaning>` | `<source>` |

Codes that must never be sent (factory reset, rename, pairing, DFU, OTA), and why they are absent.

## Deviations from the PRD

Each place the evidence differs from the PRD, and what the app does instead.

## Verify on hardware before relying on these

- `<each inferred or unverified value, and the test that would settle it>`
