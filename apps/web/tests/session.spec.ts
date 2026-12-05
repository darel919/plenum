// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { afterEach, describe, expect, it, vi } from 'vitest'
import { encodeFrame, commandCode, toHex } from '../app/core/ef/frame'
import { OP } from '../app/core/ef/spec'
import { EarbudSession, SessionTimeoutError, type SessionTiming, type SessionEvent } from '../app/core/session'

class RecordingLink {
  readonly writes: { hex: string; at: number }[] = []
  async write(bytes: Uint8Array): Promise<void> {
    this.writes.push({ hex: toHex(bytes), at: Date.now() })
  }
  codes(): string[] {
    return this.writes.map((write) => write.hex.slice(2, 6).toUpperCase())
  }
}

const fast: SessionTiming = { readTimeoutMs: 200, frameGapMs: 5, writeVerifyDelayMs: 60_000 }

afterEach(() => {
  vi.useRealTimers()
})

describe('EarbudSession', () => {
  it('resolves a read with the reply that carries the same command', async () => {
    const link = new RecordingLink()
    const session = new EarbudSession(link, fast)
    const pending = session.read(OP.batteryRead)
    await vi.waitFor(() => expect(link.writes).toHaveLength(1))
    session.receive(encodeFrame(OP.batteryRead, [80, 79]))
    const frame = await pending
    expect(Array.from(frame.payload)).toEqual([80, 79])
    expect(link.codes()).toEqual(['1014'])
  })

  it('times out when the earbuds stay silent and reports it', async () => {
    const session = new EarbudSession(new RecordingLink(), fast)
    const events: SessionEvent[] = []
    session.on((event) => events.push(event))
    await expect(session.read(OP.firmwareRead)).rejects.toBeInstanceOf(SessionTimeoutError)
    expect(events).toContainEqual({ type: 'readTimedOut', command: OP.firmwareRead })
  })

  it('refuses to read a write opcode', async () => {
    const session = new EarbudSession(new RecordingLink(), fast)
    await expect(session.read(OP.noiseModeWrite)).rejects.toThrow('is not a read')
  })

  it('spaces frames by the gap', async () => {
    const link = new RecordingLink()
    const session = new EarbudSession(link, { ...fast, frameGapMs: 60 })
    await session.send([{ command: OP.noiseModeWrite, payload: Uint8Array.from([3]) }])
    await session.send([{ command: OP.ambientModeWrite, payload: Uint8Array.from([2]) }])
    const gap = link.writes[1]!.at - link.writes[0]!.at
    expect(gap).toBeGreaterThanOrEqual(50)
  })

  it('reads a write back after the verify delay', async () => {
    const link = new RecordingLink()
    const session = new EarbudSession(link, { readTimeoutMs: 20, frameGapMs: 1, writeVerifyDelayMs: 30 })
    await session.send([{ command: OP.noiseModeWrite, payload: Uint8Array.from([3]) }])
    await vi.waitFor(() => expect(link.codes()).toContain(commandCode(OP.noiseModeRead)), { timeout: 1000 })
  })

  it('fails pending reads when closed', async () => {
    const session = new EarbudSession(new RecordingLink(), fast)
    const pending = session.read(OP.firmwareRead)
    session.close('test')
    await expect(pending).rejects.toThrow('session closed')
  })
})
