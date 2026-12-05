// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/**
 * EarFun's own frame: EF, a two-byte command (high byte first), the payload length,
 * the payload, (length + sum of payload) & 0xFF, then FE. Same layout both ways.
 */
export const EF_START = 0xef
export const EF_END = 0xfe
export const MAX_PAYLOAD = 0xff
const OVERHEAD = 6

export interface EFFrame {
  readonly command: number
  readonly payload: Uint8Array
}

export function checksum(payload: ArrayLike<number>): number {
  let sum = payload.length
  for (let index = 0; index < payload.length; index++) sum += payload[index]!
  return sum & 0xff
}

export function encodeFrame(command: number, payload: ArrayLike<number> = []): Uint8Array {
  if (payload.length > MAX_PAYLOAD) throw new RangeError(`payload too long: ${payload.length} bytes`)
  const frame = new Uint8Array(payload.length + OVERHEAD)
  frame[0] = EF_START
  frame[1] = (command >> 8) & 0xff
  frame[2] = command & 0xff
  frame[3] = payload.length
  frame.set(payload, 4)
  frame[frame.length - 2] = checksum(payload)
  frame[frame.length - 1] = EF_END
  return frame
}

/** Four hex digits, the form used in DeviceProfiles/EarFunAirPro4i/spec.json. */
export function commandCode(command: number): string {
  return command.toString(16).toUpperCase().padStart(4, '0')
}

export function toHex(bytes: ArrayLike<number>): string {
  return Array.from(bytes, (byte) => byte.toString(16).padStart(2, '0')).join('')
}

export function fromHex(hex: string): Uint8Array {
  const bytes = new Uint8Array(hex.length / 2)
  for (let index = 0; index < bytes.length; index++) {
    bytes[index] = Number.parseInt(hex.slice(index * 2, index * 2 + 2), 16)
  }
  return bytes
}

/**
 * Splits the byte stream into frames. Bytes are kept until a frame is complete. A bad
 * end byte or checksum means the stream is out of step: drop one byte and look for the next EF.
 */
export class EFStreamParser {
  private buffer: number[] = []

  get pendingByteCount(): number {
    return this.buffer.length
  }

  feed(bytes: ArrayLike<number>): EFFrame[] {
    for (let index = 0; index < bytes.length; index++) this.buffer.push(bytes[index]!)
    const frames: EFFrame[] = []
    for (;;) {
      const step = this.nextStep()
      if (step === 'needMore') break
      if (step !== 'dropped') frames.push(step)
    }
    return frames
  }

  private nextStep(): EFFrame | 'dropped' | 'needMore' {
    const start = this.buffer.indexOf(EF_START)
    if (start < 0) {
      this.buffer = []
      return 'needMore'
    }
    if (start > 0) this.buffer.splice(0, start)
    if (this.buffer.length < OVERHEAD) return 'needMore'

    const length = this.buffer[3]!
    const total = length + OVERHEAD
    if (this.buffer.length < total) return 'needMore'

    const payload = this.buffer.slice(4, 4 + length)
    if (this.buffer[total - 1] !== EF_END || this.buffer[total - 2] !== checksum(payload)) {
      this.buffer.shift()
      return 'dropped'
    }
    const command = (this.buffer[1]! << 8) | this.buffer[2]!
    this.buffer.splice(0, total)
    return { command, payload: Uint8Array.from(payload) }
  }
}
