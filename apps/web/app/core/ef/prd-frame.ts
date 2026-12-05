// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/**
 * The PRD §2.1 frame: FF 04, flags, payload length, vendor 00 0A, group, opcode, payload. No checksum.
 * Built from the PRD, not from device evidence. The device path uses the EF frame in ./frame.ts,
 * which is what the public evidence supports.
 */
export const PRD_MAGIC = [0xff, 0x04] as const
export const PRD_VENDOR = [0x00, 0x0a] as const
export const PRD_HEADER_SIZE = 8

export interface PrdFrame {
  readonly flags: 0x00 | 0x01
  readonly group: number
  readonly opcode: number
  readonly payload: Uint8Array
}

export function encodePrdFrame(frame: PrdFrame): Uint8Array {
  if (frame.flags !== 0x00 && frame.flags !== 0x01) throw new RangeError(`invalid flags ${frame.flags}`)
  if (frame.payload.length > 0xff) throw new RangeError(`payload too long: ${frame.payload.length} bytes`)
  const bytes = new Uint8Array(PRD_HEADER_SIZE + frame.payload.length)
  bytes.set([...PRD_MAGIC, frame.flags, frame.payload.length, ...PRD_VENDOR, frame.group, frame.opcode], 0)
  bytes.set(frame.payload, PRD_HEADER_SIZE)
  return bytes
}

/** Register code: group in the high byte, opcode in the low byte (0x0309 is group 03, opcode 09). */
export function prdCode(frame: Pick<PrdFrame, 'group' | 'opcode'>): number {
  return (frame.group << 8) | frame.opcode
}

/**
 * Splits a byte stream into PRD frames. Without a checksum, a frame is accepted when its magic,
 * flags and vendor are valid. Otherwise one byte is dropped and parsing resumes.
 */
export class PrdStreamParser {
  private buffer: number[] = []

  feed(bytes: ArrayLike<number>): PrdFrame[] {
    for (let index = 0; index < bytes.length; index++) this.buffer.push(bytes[index]!)
    const frames: PrdFrame[] = []
    for (;;) {
      const next = this.nextFrame()
      if (!next) break
      frames.push(next)
    }
    return frames
  }

  private nextFrame(): PrdFrame | null {
    while (this.buffer.length >= 2) {
      if (this.buffer[0] !== PRD_MAGIC[0] || this.buffer[1] !== PRD_MAGIC[1]) {
        this.buffer.shift()
        continue
      }
      if (this.buffer.length < PRD_HEADER_SIZE) return null
      const flags = this.buffer[2]!
      const length = this.buffer[3]!
      if (this.buffer[4] !== PRD_VENDOR[0] || this.buffer[5] !== PRD_VENDOR[1] || flags > 0x01) {
        this.buffer.shift()
        continue
      }
      const total = PRD_HEADER_SIZE + length
      if (this.buffer.length < total) return null
      const frame: PrdFrame = {
        flags: flags as 0x00 | 0x01,
        group: this.buffer[6]!,
        opcode: this.buffer[7]!,
        payload: Uint8Array.from(this.buffer.slice(PRD_HEADER_SIZE, total)),
      }
      this.buffer.splice(0, total)
      return frame
    }
    return null
  }
}
