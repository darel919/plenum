// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import { toHex } from '../app/core/ef/frame'
import {
  CastCodecError,
  CastStreamParser,
  decodeCastBody,
  encodeCastBody,
  encodeCastFrame,
  type CastMessage,
} from '../app/core/cast/castMessage'
import { castRequest, reportedVolume } from '../app/core/cast/castRequest'

// Fields worked out by hand from cast_channel.proto, the same bytes the macOS tests assert.
const sample = (payload: CastMessage['payload']): CastMessage => ({
  sourceID: 'a',
  destinationID: 'b',
  namespace: 'n',
  payload,
})

describe('Cast V2 frame', () => {
  it('encodes a UTF-8 message to the golden frame', () => {
    const frame = encodeCastFrame(sample({ kind: 'utf8', text: 'x' }))
    expect(toHex(frame)).toBe('00000010' + '08001201611a0162' + '22016e2800320178')
  })

  it('encodes a binary message to the golden frame', () => {
    const frame = encodeCastFrame(sample({ kind: 'binary', bytes: Uint8Array.from([0xff, 0xee]) }))
    expect(toHex(frame)).toBe('00000011' + '08001201611a0162' + '22016e' + '2801' + '3a02ffee')
  })

  it('round-trips both payload kinds through the stream parser', () => {
    const messages = [sample({ kind: 'utf8', text: 'hello' }), sample({ kind: 'binary', bytes: Uint8Array.from([1, 2, 3]) })]
    const bytes = Uint8Array.from(messages.flatMap((message) => Array.from(encodeCastFrame(message))))
    expect(new CastStreamParser().feed(bytes)).toEqual(messages)
  })

  it('holds a split frame until the rest arrives', () => {
    const bytes = encodeCastFrame(sample({ kind: 'utf8', text: 'split' }))
    const parser = new CastStreamParser()
    expect(parser.feed(bytes.slice(0, 7))).toEqual([])
    expect(parser.feed(bytes.slice(7))).toEqual([sample({ kind: 'utf8', text: 'split' })])
  })

  it('rejects a declared length above the Cast limit', () => {
    expect(() => new CastStreamParser().feed(Uint8Array.from([0x00, 0x01, 0x11, 0x70]))).toThrow(CastCodecError)
  })

  it('skips unknown fields', () => {
    const body = encodeCastBody(sample({ kind: 'utf8', text: 'x' }))
    const withUnknown = Uint8Array.from([...body, 0x48, 0x05])
    expect(decodeCastBody(withUnknown)).toEqual(sample({ kind: 'utf8', text: 'x' }))
  })

  it('reports a missing required field', () => {
    const body = Uint8Array.from([0x08, 0x00, 0x12, 0x01, 0x61, 0x1a, 0x01, 0x62, 0x28, 0x00, 0x32, 0x01, 0x78])
    expect(() => decodeCastBody(body)).toThrow('missing field 4')
  })

  it('rejects other protocol versions', () => {
    expect(() => decodeCastBody(Uint8Array.from([0x08, 0x01]))).toThrow('unsupported protocol version')
  })
})

describe('Cast control messages', () => {
  it('clamps the volume level into the receiver range', () => {
    const message = castRequest.setVolume(3, 7)
    expect(message.namespace).toBe('urn:x-cast:com.google.cast.receiver')
    expect(message.payload).toEqual({ kind: 'utf8', text: '{"type":"SET_VOLUME","requestId":7,"volume":{"level":1}}' })
  })

  it('reads volume only from RECEIVER_STATUS', () => {
    const status = '{"type":"RECEIVER_STATUS","requestId":1,"status":{"volume":{"level":0.4,"muted":false}}}'
    const reply: CastMessage = { sourceID: 'receiver-0', destinationID: 'sender-0', namespace: 'urn:x-cast:com.google.cast.receiver', payload: { kind: 'utf8', text: status } }
    expect(reportedVolume(reply)).toEqual({ level: 0.4, muted: false })
    expect(reportedVolume(castRequest.ping())).toBeNull()
  })

  it('ignores JSON that is not an object', () => {
    const reply: CastMessage = { sourceID: 'r', destinationID: 's', namespace: 'urn:x-cast:com.google.cast.receiver', payload: { kind: 'utf8', text: 'null' } }
    expect(reportedVolume(reply)).toBeNull()
  })
})
