# EarFun Air Pro 4i (TW230) control protocol

The canonical values live in [`spec.json`](spec.json). The macOS client (`apps/macos/DeviceProfiles/EarFunAirPro4i`)
mirrors them in Swift, and `EarFunAirPro4iTests` fails if the two drift. The web console reads the JSON directly.
Golden bytes come from [`tools/generate_test_vectors.py`](../../tools/generate_test_vectors.py), an independent
reference encoder that both clients must match.

## Sources and confidence

| Source | Used for | Confidence |
| --- | --- | --- |
| external protocol reference `docs/earfun/PROTOCOL.md` and `data/earfun/*.json` (GPL-3.0, read on 2026-12-05) | Frame layout, command codes, TW230 value maps, EQ encoding | Medium: decompiled from EarFun's app by a third party, not yet checked against this earbud |
| external protocol reference `EarfunFrame.kt` | Checksum and resync rules | Medium, same as above |
| PRD `earfun_air_pro_4i_control_suite_prd.md` §2 | Product intent only | Its `FF 04` framing and `0x03xx` opcodes do not match the evidence above (see deviations) |

Only facts were taken from external protocol reference. No GPL code was copied; the Swift and TypeScript are original.

## Transport

Classic Bluetooth SPP, RFCOMM service `00001101-0000-1000-8000-00805F9B34FB`. macOS finds the paired
device the user chose in Plenum, by Bluetooth address, and opens the channel from SDP. Web Serial opens the same
channel as a COM or tty port where the OS exposes one. Only one app can hold the channel at a time.

## Frame

```
EF | command (2 bytes, high first) | length (1) | payload (length) | (length + sum(payload)) & 0xFF | FE
```

The parser looks for `EF`, waits for the full frame, and checks the end byte and checksum. On a
mismatch it drops one byte and looks for the next `EF`. Frames are sent one at a time, 50 ms apart.
A read waits up to 1 s for a reply with the same command code. Each write is read back after 3 s.

## Commands (TW230)

Switches are `2` for on and `1` for off. Per-earbud fields are `[left, right]`.

| Setting | Read | Write | Payload and values |
| --- | --- | --- | --- |
| Firmware | `1010` | | ASCII text |
| Battery | `1014` | | `[left %, right %]` |
| Case battery | `1018` | | `[case %]` |
| Codec in use | `1024` | | 2 AAC, 3 aptX, 4 aptX HD, 5 aptX Adaptive, 6 aptX Lossless, 7 LDAC, else SBC |
| Power off | | `2025` | `[1]`, confirmed on screen |
| Game mode | `2030` | `2035` | switch |
| Find earbuds | `2050` | `2055` | `[left, right]`: 1 ringing, 0 stop (inferred) |
| Touch off | `2060` | `2065` | `[left, right]`: 1 off, 2 on (inferred from the "1 off" note) |
| Touch gestures | `2070` | `2075` | eight action bytes: left single, double, triple, hold; then the right's |
| Noise mode | `2080` | `2085` | 1 off, 2 ambient, 3 ANC |
| Quality | `2100` | `2105` | bit 4 (value 4) is LDAC; other bits are kept as read |
| Voice prompt volume | `2120` | `2125` | 1 0%, 2 25%, 3 50%, 4 75%, 5 100% |
| Auto power-off | `2130` | `2135` | 1 5 min, 2 10, 3 30, 4 60, 6 120, 255 never |
| Two devices (multipoint) | `2140` | `2145` | switch |
| Ambient mode | `2300` | `2305` | 1 default, 2 natural |
| ANC sub-mode | `2310` | `2315` | 1 standard, 2 balanced, 3 wind, 4 adaptive |
| Volume limit | `2320` | `2325` | 0 off, 1 90 dB, 2 80, 3 70, 4 60, 5 50 |
| Equalizer | | `2095` | one frame per band (below) |

Codes deliberately absent: `1000` factory reset (payload `AF A5`), `2015` rename, `2150` paired-device
list, `2165`/`2175`/`2185` connect, disconnect and pair. The Swift `Opcode` enum and the web `OP` table
are the allowlist, so these cannot be sent.

## Equalizer

Ten bands at 31.5, 63, 125, 250, 500, 1k, 2k, 4k, 8k and 16k Hz, each Q 0.7. Each band is one `EF 20 95`
frame with payload:

| Bytes | Field | Encoding |
| --- | --- | --- |
| 0 | band count | 10 |
| 1 | band index | 1 to 10 |
| 2-3 | master gain | signed 16-bit, dB × 60 |
| 4-5 | frequency | unsigned 16-bit, Hz × 3 (31.5 Hz sends 94) |
| 6-7 | band gain | signed 16-bit, dB × 60 |
| 8-9 | Q | unsigned 16-bit, Q × 4096 |

Band gains are one of 21 steps: −6 to −0.5 in 0.5 steps, then 0 to 4 in 0.5 steps, then 5 and 6 (the
table is in the spec). The master gain comes from the highest step on the curve, using a table that is
−11 dB for most curves. The flat curve therefore sends −11 dB. **Check on hardware that flat is not
quieter than the EarFun app's flat.**

The EQ cannot be read back. The app keeps the last curve it sent.

## Touch

Four gestures per earbud. The actions offered depend on the gesture: single and double offer volume,
track, play/pause, voice assistant and none; triple and hold add game mode, ANC off, spatial audio and
call repeat. Byte values are in the spec's `touch.actions`.

## Deviations from the PRD

These follow the evidence above. Each one changes behaviour the PRD asked for.

1. **Framing.** The device path uses the `EF` frame and the `1xxx`/`2xxx` codes above. external protocol reference's evidence for
   the Air Pro 4i supports that frame. The PRD's `FF 04` codec (§2.1) is built and tested in both clients
   (`PRDFrame`, `prd-frame.ts`), but nothing sends it to the earbuds. The `0x03xx` opcodes are not used.
2. **EQ range.** The PRD says −10 to +10 dB. The device's steps run −6 to +6 dB, so AutoEQ fits clamp
   to those.
3. **Touch lock.** The PRD's `0x0335` "lock all" is not in the evidence. Touch off is per earbud (`2065`).
4. **3D Theater, spatial audio.** The PRD asks for them as a toggle. external protocol reference's TW230 entry has no
   spatial audio, so the UI does not offer it.
5. **Microphone.** The 6-mic ENC, call sidetone and mic mode have no TW230 commands in the evidence, so
   they are not offered. The Mac uses hybrid desk mic instead (see [STATUS.md](STATUS.md)).
6. **LDAC and two devices.** Enabling LDAC turns off two devices and game mode first (the PRD's flipper).
   Enabling either of those while LDAC is on is refused.
7. **Reads and writes.** A write is sent without waiting for a reply, as external protocol reference does. The client reads
   the value back after 3 s and corrects the UI if the earbuds kept something else. The PRD's
   "retry once on 500 ms timeout" does not apply.
8. **BLE.** The PRD's `0x5A70` advertisement scan is not built. The advertisement layout is unknown, and
   external protocol reference matches the earbuds by name over SPP.

## Verify on hardware before relying on these

- Firmware read returns text; battery returns two percentages.
- Noise, ambient and ANC sub-mode writes change the earbuds (read back).
- Touch-off values (`1` off, `2` on) and find values (`1` ringing, `0` stop) behave as inferred.
- The flat EQ master gain (−11 dB) is not audibly quieter than EarFun's app.
- Every read is answered with the same command code.
- LDAC on switches the codec to LDAC (`audioMode` reads 7).
