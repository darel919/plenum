// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import { encodePrdFrame, PrdStreamParser, prdCode } from '../app/core/ef/prd-frame'
import { toHex } from '../app/core/ef/frame'

describe('PRD §2.1 frame', () => {
  it('encodes the spec header and payload', () => {
    const bytes = encodePrdFrame({ flags: 0x00, group: 0x03, opcode: 0x09, payload: Uint8Array.from([0x41]) })
    expect(toHex(bytes)).toBe('ff040001000a030941')
    expect(prdCode({ group: 0x03, opcode: 0x09 })).toBe(0x0309)
  })

  it('decodes what it encodes', () => {
    const frame = { flags: 0x01 as const, group: 0x0e, opcode: 0x0f, payload: Uint8Array.from([1, 2, 3]) }
    const parsed = new PrdStreamParser().feed(encodePrdFrame(frame))
    expect(parsed).toHaveLength(1)
    expect(parsed[0]!.group).toBe(0x0e)
    expect(Array.from(parsed[0]!.payload)).toEqual([1, 2, 3])
  })

  it('holds a split frame until complete', () => {
    const bytes = encodePrdFrame({ flags: 0x00, group: 0x02, opcode: 0x01, payload: Uint8Array.from([9, 9]) })
    const parser = new PrdStreamParser()
    expect(parser.feed(bytes.slice(0, 5))).toEqual([])
    expect(parser.feed(bytes.slice(5))).toHaveLength(1)
  })

  it('resyncs past garbage and a wrong vendor', () => {
    const good = encodePrdFrame({ flags: 0x00, group: 0x03, opcode: 0x09, payload: Uint8Array.from([0x42]) })
    const wrongVendor = Uint8Array.from([0xff, 0x04, 0x00, 0x00, 0x00, 0x0b, 0x03, 0x09])
    const parsed = new PrdStreamParser().feed(Uint8Array.from([0x11, 0x22, ...wrongVendor, ...good]))
    expect(parsed).toHaveLength(1)
    expect(parsed[0]!.opcode).toBe(0x09)
  })

  it('rejects bad flags and oversized payloads', () => {
    expect(() => encodePrdFrame({ flags: 0x02 as never, group: 0, opcode: 0, payload: new Uint8Array() })).toThrow(RangeError)
    expect(() => encodePrdFrame({ flags: 0x00, group: 0, opcode: 0, payload: new Uint8Array(256) })).toThrow(RangeError)
  })
})
