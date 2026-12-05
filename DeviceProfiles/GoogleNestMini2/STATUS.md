# Google Nest Mini (2nd Gen) status

Protocol and code details are in [CAST.md](CAST.md). "Built" means it exists and was compiled or tested here.
"Hardware" means it has not run against a speaker, so it is unverified.

## Milestones

| Milestone | Built | Not built or unverified |
| --- | --- | --- |
| 2. macOS client | Nest discovery (`NWBrowser`), TLS session with heartbeat, volume and mute, speaker panel. Mac audio to the speaker: process-tap capture, 24-bit FLAC, LAN server, `LAUNCH`/`LOAD`. Discovery and Bluetooth output observation run only while the window is open | Playback on a real Nest (Hardware). Capture on a real output route (Hardware). Stereo pair, Bass/Treble, group delay (no public protocol) |
| 3. Web console | Cast framing and manifest in TypeScript, checked against the Swift bytes. No Cast control in the web console (decision 1) | Cast control from the web (removed, decision 1). Media playback from the web (a browser cannot host the LAN stream) |

## Requirements

| ID | Status | Note |
| --- | --- | --- |
| FR-07 Nest Cast and lossless audio | Partly met | Discovery, volume, mute, and 24-bit FLAC playback of the Mac's audio built. Unverified on a speaker. Stereo pair, Bass/Treble and group delay not built |

## Decisions

1. **Web Cast panel removed.** The PRD asks for the Cast Web Sender SDK. The SDK loads from `gstatic.com`, which
   conflicts with the zero-external-calls goal. Its loader only fetches the framework from Google's servers at
   runtime, so bundling it would not remove the call. The Default Media Receiver needs no developer account; the
   $5 fee applies to custom receivers. Removed at the user's request. The Mac app keeps Cast control.
2. **FLAC is lossless but not compressed.** Subframes are VERBATIM, so 24-bit 96 kHz stereo is about 4.6 Mbit/s.
3. **The stream is open to the LAN while it plays.** It is served on all interfaces behind a random token.
   See CAST.md.
4. **TLS to the speaker is unverified.** The socket accepts the receiver's self-signed certificate without
   validation. See CAST.md.
5. **Stereo pair, Bass/Treble, group delay, Wi-Fi RSSI and ultrasonic proximity are not built.** No public protocol
   is documented for them. The Bluetooth A2DP sink below is a standard profile, so it needs no private protocol, but
   playback over it is unverified.

## Bluetooth services

The window selects this profile when the Nest Mini is the Mac's default Bluetooth audio output. This identifies the
current audio route only; Cast controls still need a receiver discovered on the network.

Read on this Mac with the device connected, firmware 20.3.6. The read was a service discovery query only. It sent no
commands to the device.

- Advanced Audio Sink (A2DP sink, L2CAP PSM 25).
- AV Remote Control Target (AVRCP target, PSM 23) and an AVRCP controller record on the same PSM.
- GAP and GATT records over ATT (PSM 31).
- PnP Information record.

No serial port, hands-free or HID record. Playback over A2DP was not tested.

GATT was not read. The device did not advertise over BLE while it was connected to this Mac, and a 25 s BLE scan after
it was disconnected did not find it either. An ATT channel on PSM 31 over the classic link failed to open (IOReturn
error -536870212).

## Hardware checks (not run)

- `CONNECT`, `GET_STATUS`, `SET_VOLUME`, `LAUNCH` and `LOAD` get replies from a Nest Mini 2 on the LAN.
- The 5 s `PING`/`PONG` heartbeat keeps the session open.
- The Nest plays the stream and the sample rate matches the tap (96 kHz on a 96 kHz output).
- The System Audio Recording prompt appears once, and the tap captures audio.
- Whether the receiver accepts `CONNECT` without the optional `origin` fields.
