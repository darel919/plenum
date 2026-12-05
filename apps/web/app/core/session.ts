// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { encodeFrame, EFStreamParser, commandCode, type EFFrame } from './ef/frame'
import { OP, TIMING, VERIFYING_READ } from './ef/spec'

/** Byte pipe to the earbuds: a Web Serial port in the browser, or a test double. */
export interface ByteLink {
  write(bytes: Uint8Array): Promise<void>
}

export type SessionEvent =
  | { type: 'frame'; frame: EFFrame; direction: 'sent' | 'received' }
  | { type: 'readTimedOut'; command: number }
  | { type: 'closed'; reason: string }

export interface SessionTiming {
  readTimeoutMs: number
  frameGapMs: number
  writeVerifyDelayMs: number
}

export const DEVICE_TIMING: SessionTiming = {
  readTimeoutMs: TIMING.readTimeoutMs,
  frameGapMs: TIMING.frameGapMs,
  writeVerifyDelayMs: TIMING.writeVerifyDelayMs,
}

export class SessionTimeoutError extends Error {
  constructor(readonly command: number) {
    super(`no reply to ${commandCode(command)}`)
    this.name = 'SessionTimeoutError'
  }
}

interface PendingRead {
  command: number
  resolve: (frame: EFFrame) => void
  reject: (error: Error) => void
  timer: ReturnType<typeof setTimeout>
}

/**
 * One connection. Frames go out one at a time with a gap between them. A read waits for
 * its reply. Each write is read back after a delay, so the UI can correct itself.
 */
export class EarbudSession {
  private readonly parser = new EFStreamParser()
  private readonly listeners = new Set<(event: SessionEvent) => void>()
  private queue: Promise<unknown> = Promise.resolve()
  private pending: PendingRead | null = null
  private lastWriteAt = 0
  private closed = false

  constructor(
    private readonly link: ByteLink,
    private readonly timing: SessionTiming = DEVICE_TIMING,
  ) {}

  on(listener: (event: SessionEvent) => void): () => void {
    this.listeners.add(listener)
    return () => this.listeners.delete(listener)
  }

  /** Feed bytes from the link. Replies to a waiting read resolve it. */
  receive(bytes: ArrayLike<number>): void {
    for (const frame of this.parser.feed(bytes)) {
      this.emit({ type: 'frame', frame, direction: 'received' })
      if (this.pending && this.pending.command === frame.command) {
        clearTimeout(this.pending.timer)
        this.pending.resolve(frame)
        this.pending = null
      }
    }
  }

  /** Sends the frames for a command, then schedules the read-back of the value it changed. */
  send(frames: EFFrame[]): Promise<void> {
    return this.enqueue(async () => {
      for (const item of frames) await this.transmit(item)
      for (const item of frames) {
        const verifying = VERIFYING_READ[item.command]
        if (verifying !== undefined) this.scheduleVerification(verifying)
      }
    })
  }

  /** Asks the earbuds for one value. Only read opcodes are accepted. */
  read(command: number): Promise<EFFrame> {
    if (!isReadCode(command)) return Promise.reject(new Error(`${commandCode(command)} is not a read`))
    return this.enqueue(() => this.requestReply(command))
  }

  close(reason: string): void {
    if (this.closed) return
    this.closed = true
    if (this.pending) {
      clearTimeout(this.pending.timer)
      this.pending.reject(new Error('session closed'))
      this.pending = null
    }
    this.emit({ type: 'closed', reason })
  }

  private enqueue<T>(task: () => Promise<T>): Promise<T> {
    const run = this.queue.then(task, task)
    this.queue = run.catch(() => undefined)
    return run
  }

  private requestReply(command: number): Promise<EFFrame> {
    return new Promise<EFFrame>((resolve, reject) => {
      if (this.closed) return reject(new Error('session closed'))
      const timer = setTimeout(() => {
        if (this.pending?.command !== command) return
        this.pending = null
        reject(new SessionTimeoutError(command))
        this.emit({ type: 'readTimedOut', command })
      }, this.timing.readTimeoutMs)
      this.pending = { command, resolve, reject, timer }
      this.transmit({ command, payload: new Uint8Array() }).catch((error: unknown) => {
        if (this.pending?.command === command) {
          clearTimeout(timer)
          this.pending = null
        }
        reject(error instanceof Error ? error : new Error(String(error)))
      })
    })
  }

  private async transmit(item: EFFrame): Promise<void> {
    if (this.closed) throw new Error('session closed')
    const wait = this.lastWriteAt + this.timing.frameGapMs - Date.now()
    if (wait > 0) await delay(wait)
    this.lastWriteAt = Date.now()
    await this.link.write(encodeFrame(item.command, item.payload))
    this.emit({ type: 'frame', frame: item, direction: 'sent' })
  }

  private scheduleVerification(command: number): void {
    setTimeout(() => {
      this.read(command).catch(() => undefined)
    }, this.timing.writeVerifyDelayMs)
  }

  private emit(event: SessionEvent): void {
    for (const listener of this.listeners) listener(event)
  }
}

const READ_CODES = new Set<number>(
  Object.entries(OP)
    .filter(([name]) => name.endsWith('Read'))
    .map(([, code]) => code),
)

export function isReadCode(command: number): boolean {
  return READ_CODES.has(command)
}

function delay(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms))
}
