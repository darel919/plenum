// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { PROTOCOL } from './spec'

/** Named values from DeviceProfiles/EarFunAirPro4i/spec.json, keyed the way the spec names them. */
export const NOISE = PROTOCOL.values.noiseMode
export const CANCEL = PROTOCOL.values.noiseCancelMode
export const AMBIENT = PROTOCOL.values.ambientMode
export const VOICE_PROMPT = PROTOCOL.values.voicePromptVolume
export const AUTO_OFF = PROTOCOL.values.autoOff
export const VOLUME_LIMIT = PROTOCOL.values.volumeLimit

export type NoiseKey = keyof typeof NOISE
export type CancelKey = keyof typeof CANCEL
export type AmbientKey = keyof typeof AMBIENT
export type VoiceKey = keyof typeof VOICE_PROMPT
export type AutoOffKey = keyof typeof AUTO_OFF
export type VolumeLimitKey = keyof typeof VOLUME_LIMIT

/** Spec keys mapped to their byte value, and back. */
export function byteFor<T extends Record<string, number>>(table: T, key: keyof T): number {
  return table[key] as number
}

export function keyFor<T extends Record<string, number>>(table: T, byte: number | undefined): keyof T | undefined {
  if (byte === undefined) return undefined
  return (Object.keys(table) as (keyof T)[]).find((key) => table[key] === byte)
}

/** Touch actions: name to byte, from the spec's touch.actions table. */
export const TOUCH_ACTIONS: Readonly<Record<string, number>> = PROTOCOL.touch.actions

export const TOUCH_GESTURES = ['single', 'double', 'triple', 'hold'] as const
export type TouchGestureKey = (typeof TOUCH_GESTURES)[number]

export function offeredActions(gesture: TouchGestureKey): string[] {
  return (PROTOCOL.touch.offered as Record<string, string[]>)[gesture] ?? []
}

/** Codec names from the spec's audioMode table; anything unlisted is SBC. */
export function codecLabel(byte: number | undefined): string | undefined {
  if (byte === undefined) return undefined
  const labels = PROTOCOL.values.audioMode as Record<string, string>
  return labels[String(byte)] ?? labels.default
}

export const LDAC_BIT: number = (PROTOCOL.commands.quality as { bits: { ldac: number } }).bits.ldac
