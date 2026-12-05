# Google Cast control (Nest Mini 2nd Gen)

Code: `apps/macos/DeviceProfiles/GoogleNestMini2/Cast` (framing, messages, identity), `apps/macos/DeviceProfiles/GoogleNestMini2/Audio`
(FLAC encoder, sample blocks), `apps/macos/App/Cast` (Bonjour browse, TLS session,
controller) and `apps/macos/App/Stream` (LAN server, system audio capture).
The web mirror of the framing is `apps/web/app/core/cast`. Both clients are tested against the same hand-worked bytes.

## Discovery

`NWBrowser` browses `_googlecast._tcp`. The TXT record supplies `id` (UUID), `fn` (friendly name),
`md` (model, `Google Nest Mini`) and `ca` (capability bits, kept raw). A record without `id`, `fn` or
`md` is ignored. macOS needs `NSLocalNetworkUsageDescription` and `NSBonjourServices` in Info.plist
before it shows any results.

## Frames and messages

- Frame: 4-byte big-endian body length, then a `CastMessage` protobuf body. Bodies over 64 KiB are
  rejected as corruption.
- `CastMessage` fields: 1 protocol version (always 0), 2 source, 3 destination, 4 namespace,
  5 payload type (0 UTF-8, 1 binary), 6 UTF-8 payload, 7 binary payload. Unknown fields are skipped.
- Sender `sender-0`. Payloads are JSON.

| Namespace | Used for |
| --- | --- |
| `urn:x-cast:com.google.cast.tp.connection` | `CONNECT` to the receiver, then to a launched app's transport |
| `urn:x-cast:com.google.cast.tp.heartbeat` | `PING` every 5 s; answers the receiver's `PING` with `PONG` |
| `urn:x-cast:com.google.cast.receiver` | `GET_STATUS`, `SET_VOLUME` (level or mute), `LAUNCH`, `STOP`; reads `RECEIVER_STATUS` |
| `urn:x-cast:com.google.cast.media` | `LOAD` a URL on the launched app's transport (`destination` = `transportId`) |

Volume runs on the receiver's own channel, so the speaker's level can change without launching an app.

## Playing the Mac's audio

1. `SystemAudioCapture` creates a CoreAudio process tap on the whole system output (macOS 14.2 or later)
   and a private aggregate device for it. macOS asks for System Audio Recording permission the first time.
2. `FLACEncodingPump` turns the Float32 samples into 24-bit integers and encodes 4096-sample blocks as FLAC.
   The stream is at the tap's own sample rate, so output at 96 kHz gives 96 kHz FLAC.
3. `FLACStreamServer` listens on a random port and serves the stream at `/<token>.flac`. Any other
   path returns 404. The token is random for each playback, so only the speaker that was sent the URL can read the audio.
4. The app sends `LAUNCH` for `CC1AD845` (default media receiver), waits up to 15 s for the app's
   `sessionId` and `transportId`, then `CONNECT`s to the transport and sends `LOAD` with the URL,
   `contentType` `audio/flac` and `streamType` `LIVE`.

The stream is FLAC with VERBATIM subframes. It is lossless and valid FLAC, but not compressed, so a
24-bit 96 kHz stereo stream is about 4.6 Mbit/s. The LAN can carry that. A later change can add prediction.

**Exposure.** The server listens on all interfaces while playback runs, because the speaker has to reach it.
Anyone on the same network who learns the random token can hear the Mac's audio for as long as playback runs.
Playback ends when the user turns it off, disconnects the speaker, or quits the app.

## Transport

TLS to the port in the Bonjour record (8009 for Cast). Cast receivers present a self-signed
certificate, so the chain is not validated (`sec_protocol_options_set_verify_block` accepts it).
Certificate pinning is not implemented. The socket is LAN-only.

## Web console

The web console has no Cast control. Its only Cast code is `apps/web/app/core/cast`, which the tests use to check
framing bytes. The Cast sender SDK was removed: it loads from `gstatic.com`, which the zero-external-calls goal
rules out, and a browser cannot host the LAN stream the speaker would load.

## Verified and not verified

| Check | Status |
| --- | --- |
| Frame and protobuf bytes (encode, decode, split frames, unknown fields, size limit), both clients | Tested |
| FLAC frames and STREAMINFO against an independent Python reference, and CRC-8 and CRC-16 check values | Tested |
| A served FLAC stream decodes to the exact input PCM with `ffmpeg -err_detect explode` | Verified once with a scratch harness (3 frames, 96 kHz, 24-bit, stereo) |
| The LAN server: 200 with `audio/flac` for the right token, 404 for any other path | Verified once with `curl` |
| TXT record parsing, Nest manifest, launched-app parsing, LOAD and LAUNCH JSON | Tested |
| `CONNECT`, heartbeat, `GET_STATUS`, `SET_VOLUME`, `LAUNCH` and `LOAD` against a real Nest Mini 2 | **Not run.** No speaker was available |
| Whether the receiver accepts `CONNECT` without the optional `origin` and `userAgent` fields | **Not run** |
| Capture from the CoreAudio tap, including the permission prompt and the tap's real sample rate | **Not run.** The code compiles |
| Stereo pair, Bass/Treble DSP, group delay, Wi-Fi RSSI | **Not built.** No public protocol is documented for these |
