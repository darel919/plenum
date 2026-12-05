// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import type { CastMessage } from './castMessage'

/** Cast V2 namespaces and endpoint IDs. Mirrors apps/macos/DeviceProfiles/GoogleNestMini2/Cast/CastRequest.swift. */
export const CAST_NAMESPACE = {
  connection: 'urn:x-cast:com.google.cast.tp.connection',
  heartbeat: 'urn:x-cast:com.google.cast.tp.heartbeat',
  receiver: 'urn:x-cast:com.google.cast.receiver',
} as const

export const CAST_SENDER_ID = 'sender-0'
export const CAST_RECEIVER_ID = 'receiver-0'

function control(namespace: string, body: Record<string, unknown>): CastMessage {
  return {
    sourceID: CAST_SENDER_ID,
    destinationID: CAST_RECEIVER_ID,
    namespace,
    payload: { kind: 'utf8', text: JSON.stringify(body) },
  }
}

export const castRequest = {
  connect: (): CastMessage => control(CAST_NAMESPACE.connection, { type: 'CONNECT' }),
  ping: (): CastMessage => control(CAST_NAMESPACE.heartbeat, { type: 'PING' }),
  pong: (): CastMessage => control(CAST_NAMESPACE.heartbeat, { type: 'PONG' }),
  getStatus: (requestId: number): CastMessage =>
    control(CAST_NAMESPACE.receiver, { type: 'GET_STATUS', requestId }),
  /** Clamped to the 0...1 range the receiver accepts. */
  setVolume: (level: number, requestId: number): CastMessage =>
    control(CAST_NAMESPACE.receiver, {
      type: 'SET_VOLUME',
      requestId,
      volume: { level: Math.min(Math.max(level, 0), 1) },
    }),
  setMuted: (muted: boolean, requestId: number): CastMessage =>
    control(CAST_NAMESPACE.receiver, { type: 'SET_VOLUME', requestId, volume: { muted } }),
}

export interface CastVolume {
  level?: number
  muted?: boolean
}

/** Reads the volume from a RECEIVER_STATUS message, or returns null for any other message. */
export function reportedVolume(message: CastMessage): CastVolume | null {
  if (message.namespace !== CAST_NAMESPACE.receiver || message.payload.kind !== 'utf8') return null
  let object: unknown
  try {
    object = JSON.parse(message.payload.text)
  } catch {
    return null
  }
  if (typeof object !== 'object' || object === null) return null
  const status = object as { type?: unknown; status?: { volume?: CastVolume } }
  if (status.type !== 'RECEIVER_STATUS' || !status.status?.volume) return null
  const { level, muted } = status.status.volume
  return { level, muted }
}
