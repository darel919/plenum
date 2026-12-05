// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import vectors from '../../../DeviceProfiles/EarFunAirPro4i/test-vectors.json'
import spec from '../../../DeviceProfiles/EarFunAirPro4i/spec.json'
import { EFStreamParser, checksum, commandCode, encodeFrame, fromHex, toHex } from '../app/core/ef/frame'
import { bandFrameBytes } from '../app/core/ef/equalizer'
import { OP, READ_ON_CONNECT } from '../app/core/ef/spec'
import { isReadCode } from '../app/core/session'

describe('frame codec against the shared reference vectors', () => {
  it.each(vectors.encode)('encodes $name', (entry) => {
    const bytes = encodeFrame(Number.parseInt(entry.command, 16), fromHex(entry.payload))
    expect(toHex(bytes)).toBe(entry.hex)
  })

  it('encodes each equalizer band frame exactly as the reference does', () => {
    const block = vectors.equalizerBands[0]!
    expect(bandFrameBytes(block.gainsDb).map(toHex)).toEqual(block.frames)
  })

  it.each(vectors.parse)('parses: $name', (testCase) => {
    const parser = new EFStreamParser()
    const frames = parser.feed(fromHex(testCase.input))
    expect(frames.map((frame) => commandCode(frame.command))).toEqual(testCase.frames.map((frame) => frame.command))
    expect(frames.map((frame) => toHex(frame.payload))).toEqual(testCase.frames.map((frame) => frame.payload))
  })

  it('holds a split frame until the rest arrives', () => {
    const frame = encodeFrame(0x2085, [3])
    const parser = new EFStreamParser()
    expect(parser.feed(frame.slice(0, 3))).toEqual([])
    expect(parser.feed(frame.slice(3))).toHaveLength(1)
    expect(parser.pendingByteCount).toBe(0)
  })

  it('computes the checksum as length plus payload, modulo 256', () => {
    expect(checksum([])).toBe(0)
    expect(checksum([0xff, 0x02])).toBe(3)
  })
})

describe('spec consistency', () => {
  it('uses only the codes the spec lists as read or write', () => {
    const commands = spec.commands as Record<string, { read?: string; write?: string }>
    const reads = new Set(Object.values(commands).map((entry) => entry.read).filter(Boolean))
    const writes = new Set(Object.values(commands).map((entry) => entry.write).filter(Boolean))
    for (const [name, code] of Object.entries(OP)) {
      const hex = commandCode(code)
      if (name.endsWith('Read')) expect(reads.has(hex), name).toBe(true)
      else expect(writes.has(hex), name).toBe(true)
    }
  })

  it('never sends the codes the spec marks as never-send', () => {
    for (const entry of spec.neverSend) {
      expect(isReadCode(Number.parseInt(entry.code, 16))).toBe(false)
      expect(Object.values(OP)).not.toContain(Number.parseInt(entry.code, 16))
    }
  })

  it('connects by reading every read code it knows', () => {
    const readOps = Object.entries(OP).filter(([name]) => name.endsWith('Read')).map(([, code]) => code)
    expect([...READ_ON_CONNECT].sort()).toEqual([...readOps].sort())
  })
})
