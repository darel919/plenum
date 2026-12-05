// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/**
 * Google Cast V2 `CastMessage` and its 4-byte length-prefixed frame. Mirrors
 * apps/macos/DeviceProfiles/GoogleNestMini2/Cast; both are tested against the same hand-worked bytes.
 */

export type CastPayload = { kind: 'utf8'; text: string } | { kind: 'binary'; bytes: Uint8Array }

export interface CastMessage {
  sourceID: string
  destinationID: string
  namespace: string
  payload: CastPayload
}

export class CastCodecError extends Error {}

/** Receivers reject larger messages, so a bigger declared length is treated as corruption. */
export const CAST_MAX_BODY = 64 * 1024

const encoder = new TextEncoder()
const decoder = new TextDecoder('utf-8', { fatal: true })

function varint(value: number): number[] {
  const out: number[] = []
  let rest = value
  do {
    const low = rest % 128
    rest = Math.floor(rest / 128)
    out.push(rest > 0 ? low | 0x80 : low)
  } while (rest > 0)
  return out
}

function varintField(number: number, value: number): number[] {
  return [...varint(number * 8), ...varint(value)]
}

function bytesField(number: number, bytes: Uint8Array): number[] {
  return [...varint(number * 8 + 2), ...varint(bytes.length), ...bytes]
}

/** Protobuf body without the length prefix. Field 1 is always CASTV2_1_0 (value 0). */
export function encodeCastBody(message: CastMessage): Uint8Array {
  const parts: number[] = [...varintField(1, 0)]
  parts.push(...bytesField(2, encoder.encode(message.sourceID)))
  parts.push(...bytesField(3, encoder.encode(message.destinationID)))
  parts.push(...bytesField(4, encoder.encode(message.namespace)))
  if (message.payload.kind === 'utf8') {
    parts.push(...varintField(5, 0), ...bytesField(6, encoder.encode(message.payload.text)))
  } else {
    parts.push(...varintField(5, 1), ...bytesField(7, message.payload.bytes))
  }
  return Uint8Array.from(parts)
}

interface WireField {
  varint?: number
  bytes?: Uint8Array
}

function readVarint(data: Uint8Array, start: number): [number, number] {
  let value = 0
  let scale = 1
  for (let offset = start; offset < data.length && offset - start < 10; offset++) {
    value += (data[offset]! & 0x7f) * scale
    if ((data[offset]! & 0x80) === 0) return [value, offset + 1]
    scale *= 128
  }
  throw new CastCodecError('malformed varint')
}

function readFields(body: Uint8Array): Map<number, WireField> {
  const fields = new Map<number, WireField>()
  let offset = 0
  while (offset < body.length) {
    const [tag, afterTag] = readVarint(body, offset)
    const number = Math.floor(tag / 8)
    const wireType = tag % 8
    offset = afterTag
    if (wireType === 0) {
      const [value, next] = readVarint(body, offset)
      fields.set(number, { varint: value })
      offset = next
    } else if (wireType === 2) {
      const [length, afterLength] = readVarint(body, offset)
      if (afterLength + length > body.length) throw new CastCodecError('truncated field')
      fields.set(number, { bytes: body.slice(afterLength, afterLength + length) })
      offset = afterLength + length
    } else if (wireType === 1 || wireType === 5) {
      offset += wireType === 1 ? 8 : 4
    } else {
      throw new CastCodecError('unsupported wire type')
    }
  }
  return fields
}

function requiredBytes(fields: Map<number, WireField>, number: number): Uint8Array {
  const bytes = fields.get(number)?.bytes
  if (!bytes) throw new CastCodecError(`missing field ${number}`)
  return bytes
}

function requiredText(fields: Map<number, WireField>, number: number): string {
  try {
    return decoder.decode(requiredBytes(fields, number))
  } catch (error) {
    if (error instanceof CastCodecError) throw error
    throw new CastCodecError(`field ${number} is not UTF-8`)
  }
}

function payloadOf(fields: Map<number, WireField>): CastPayload {
  const payloadType = fields.get(5)?.varint
  if (payloadType === undefined) throw new CastCodecError('missing field 5')
  if (payloadType === 0) return { kind: 'utf8', text: requiredText(fields, 6) }
  if (payloadType === 1) return { kind: 'binary', bytes: requiredBytes(fields, 7) }
  throw new CastCodecError('unknown payload type')
}

export function decodeCastBody(body: Uint8Array): CastMessage {
  const fields = readFields(body)
  const version = fields.get(1)?.varint
  if (version === undefined) throw new CastCodecError('missing field 1')
  if (version !== 0) throw new CastCodecError('unsupported protocol version')
  return {
    sourceID: requiredText(fields, 2),
    destinationID: requiredText(fields, 3),
    namespace: requiredText(fields, 4),
    payload: payloadOf(fields),
  }
}

/** Frames a message: 4-byte big-endian body length, then the protobuf body. */
export function encodeCastFrame(message: CastMessage): Uint8Array {
  const body = encodeCastBody(message)
  if (body.length > CAST_MAX_BODY) throw new CastCodecError('frame too large')
  const frame = new Uint8Array(4 + body.length)
  new DataView(frame.buffer).setUint32(0, body.length)
  frame.set(body, 4)
  return frame
}

/** Splits a byte stream into Cast messages. A partial frame waits for more bytes. */
export class CastStreamParser {
  private buffer = new Uint8Array(0)

  feed(chunk: Uint8Array): CastMessage[] {
    const joined = new Uint8Array(this.buffer.length + chunk.length)
    joined.set(this.buffer)
    joined.set(chunk, this.buffer.length)
    this.buffer = joined

    const messages: CastMessage[] = []
    for (let body = this.nextBody(); body; body = this.nextBody()) {
      messages.push(decodeCastBody(body))
    }
    return messages
  }

  private nextBody(): Uint8Array | undefined {
    if (this.buffer.length < 4) return undefined
    const length = new DataView(this.buffer.buffer, this.buffer.byteOffset, 4).getUint32(0)
    if (length > CAST_MAX_BODY) throw new CastCodecError('frame too large')
    if (this.buffer.length < 4 + length) return undefined
    const body = this.buffer.slice(4, 4 + length)
    this.buffer = this.buffer.slice(4 + length)
    return body
  }
}
