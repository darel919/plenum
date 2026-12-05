// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { codecLabel, keyFor, AMBIENT, AUTO_OFF, CANCEL, NOISE, VOICE_PROMPT, VOLUME_LIMIT, LDAC_BIT, TOUCH_ACTIONS, type AmbientKey, type AutoOffKey, type CancelKey, type NoiseKey, type VolumeLimitKey, type VoiceKey } from './values'
import { type Earbud, OP, SWITCH } from './spec'
import type { EFFrame } from './frame'
import type { Command } from './commands'

/** What the client knows. A field is undefined until the earbuds have answered for it. */
export interface EarbudState {
  firmware?: string
  batteryLeft?: number
  batteryRight?: number
  caseBattery?: number
  codec?: string
  noise?: NoiseKey
  cancelMode?: CancelKey
  ambient?: AmbientKey
  gameMode?: boolean
  multipoint?: boolean
  qualityBits?: number
  voicePrompt?: VoiceKey
  autoOff?: AutoOffKey
  volumeLimit?: VolumeLimitKey
  ringing?: Earbud[]
  touchOff?: Earbud[]
  /** Eight action bytes: left single, double, triple, hold, then the right's. */
  touchMap?: number[]
}

export const ldacOn = (state: EarbudState): boolean | undefined =>
  state.qualityBits === undefined ? undefined : (state.qualityBits & LDAC_BIT) !== 0

/** Applies one frame from the earbuds. Returns true if a field changed. */
export function applyFrame(state: EarbudState, frame: EFFrame): boolean {
  const before = JSON.stringify(state)
  decode(state, frame)
  return JSON.stringify(state) !== before
}

function decode(state: EarbudState, frame: EFFrame): void {
  const payload = frame.payload
  const first = payload[0]
  switch (frame.command) {
    case OP.firmwareRead:
      state.firmware = firmwareText(payload) ?? state.firmware
      return
    case OP.batteryRead:
      state.batteryLeft = percent(payload, 0)
      state.batteryRight = percent(payload, 1)
      return
    case OP.caseBatteryRead:
      state.caseBattery = percent(payload, 0)
      return
    case OP.audioModeRead:
      state.codec = codecLabel(first)
      return
    case OP.gameModeRead:
      state.gameMode = switchOn(payload, 0) ?? state.gameMode
      return
    case OP.multipointRead:
      state.multipoint = switchOn(payload, 0) ?? state.multipoint
      return
    case OP.qualityRead:
      state.qualityBits = first ?? state.qualityBits
      return
    case OP.noiseModeRead:
      state.noise = keyFor(NOISE, first) as NoiseKey | undefined
      return
    case OP.noiseCancelModeRead:
      state.cancelMode = keyFor(CANCEL, first) as CancelKey | undefined
      return
    case OP.ambientModeRead:
      state.ambient = keyFor(AMBIENT, first) as AmbientKey | undefined
      return
    case OP.voicePromptRead:
      state.voicePrompt = keyFor(VOICE_PROMPT, first) as VoiceKey | undefined
      return
    case OP.autoOffRead:
      state.autoOff = keyFor(AUTO_OFF, first) as AutoOffKey | undefined
      return
    case OP.volumeLimitRead:
      state.volumeLimit = keyFor(VOLUME_LIMIT, first) as VolumeLimitKey | undefined
      return
    case OP.findRead:
      state.ringing = earbudSet(payload, (value) => value === 1) ?? state.ringing
      return
    case OP.touchOffRead:
      state.touchOff = earbudSet(payload, (value) => value === 1) ?? state.touchOff
      return
    case OP.touchGesturesRead:
      if (payload.length === 8 && payload.every((byte) => Object.values(TOUCH_ACTIONS).includes(byte))) {
        state.touchMap = Array.from(payload)
      }
      return
    default:
      return
  }
}

/** The state the earbuds should report once `command` lands; shown at once, then verified. */
export function predictAfter(state: EarbudState, command: Command): EarbudState {
  const next: EarbudState = { ...state }
  switch (command.kind) {
    case 'noise': next.noise = command.mode; break
    case 'cancelMode': next.cancelMode = command.mode; break
    case 'ambient': next.ambient = command.mode; break
    case 'gameMode': next.gameMode = command.on; break
    case 'multipoint': next.multipoint = command.on; break
    case 'ldac': next.qualityBits = command.on ? command.base | LDAC_BIT : command.base & ~LDAC_BIT; break
    case 'voicePrompt': next.voicePrompt = command.key; break
    case 'autoOff': next.autoOff = command.key; break
    case 'volumeLimit': next.volumeLimit = command.key; break
    case 'find': next.ringing = command.ringing; break
    case 'touchOff': next.touchOff = command.off; break
    case 'touchMap': next.touchMap = command.map; break
    default: break
  }
  return next
}

function percent(payload: Uint8Array, index: number): number | undefined {
  const value = payload[index]
  return value !== undefined && value <= 100 ? value : undefined
}

function switchOn(payload: Uint8Array, index: number): boolean | undefined {
  const value = payload[index]
  return value === undefined ? undefined : value === SWITCH.on
}

function earbudSet(payload: Uint8Array, matches: (value: number) => boolean): Earbud[] | undefined {
  if (payload.length < 2) return undefined
  return (['left', 'right'] as const).filter((_, index) => matches(payload[index]!))
}

/** ASCII text when every byte is printable; otherwise dotted numbers. */
export function firmwareText(payload: Uint8Array): string | undefined {
  if (payload.length === 0) return undefined
  const printable = payload.every((byte) => byte >= 0x20 && byte <= 0x7e)
  return printable ? new TextDecoder().decode(payload) : Array.from(payload).join('.')
}
