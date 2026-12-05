// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import type { EFFrame } from './frame'
import { bandFrames } from './equalizer'
import { OP, SWITCH, type Earbud } from './spec'
import { AMBIENT, AUTO_OFF, CANCEL, LDAC_BIT, NOISE, TOUCH_ACTIONS, VOICE_PROMPT, VOLUME_LIMIT, byteFor, type AmbientKey, type AutoOffKey, type CancelKey, type NoiseKey, type VoiceKey, type VolumeLimitKey } from './values'
import type { EarbudState } from './state'
import { ldacOn } from './state'

/** A user-level request. Each kind maps to one or more frames. */
export type Command =
  | { kind: 'read'; opcode: number }
  | { kind: 'noise'; mode: NoiseKey }
  | { kind: 'cancelMode'; mode: CancelKey }
  | { kind: 'ambient'; mode: AmbientKey }
  | { kind: 'gameMode'; on: boolean }
  | { kind: 'multipoint'; on: boolean }
  /** `base` is the last known quality byte; only the LDAC bit changes. */
  | { kind: 'ldac'; on: boolean; base: number }
  | { kind: 'voicePrompt'; key: VoiceKey }
  | { kind: 'autoOff'; key: AutoOffKey }
  | { kind: 'volumeLimit'; key: VolumeLimitKey }
  | { kind: 'find'; ringing: Earbud[] }
  | { kind: 'touchOff'; off: Earbud[] }
  | { kind: 'touchMap'; map: number[] }
  | { kind: 'powerOff' }
  | { kind: 'equalizer'; gains: number[] }

export type SafetyReason = 'ldacIsActive' | 'playPauseWouldBeRemoved'

export class SafetyError extends Error {
  constructor(readonly reason: SafetyReason) {
    super(reason)
    this.name = 'SafetyError'
  }
}

const frame = (command: number, payload: number[]): EFFrame => ({ command, payload: Uint8Array.from(payload) })

/** Per-earbud bytes: `active` for the earbuds in the set, `idle` for the rest. */
function perEarbud(set: Earbud[], active: number, idle: number): number[] {
  return (['left', 'right'] as const).map((earbud) => (set.includes(earbud) ? active : idle))
}

export function commandFrames(command: Command): EFFrame[] {
  switch (command.kind) {
    case 'read':
      return [frame(command.opcode, [])]
    case 'noise':
      return [frame(OP.noiseModeWrite, [byteFor(NOISE, command.mode)])]
    case 'cancelMode':
      return [frame(OP.noiseCancelModeWrite, [byteFor(CANCEL, command.mode)])]
    case 'ambient':
      return [frame(OP.ambientModeWrite, [byteFor(AMBIENT, command.mode)])]
    case 'gameMode':
      return [frame(OP.gameModeWrite, [command.on ? SWITCH.on : SWITCH.off])]
    case 'multipoint':
      return [frame(OP.multipointWrite, [command.on ? SWITCH.on : SWITCH.off])]
    case 'ldac': {
      const bits = command.on ? command.base | LDAC_BIT : command.base & ~LDAC_BIT
      return [frame(OP.qualityWrite, [bits])]
    }
    case 'voicePrompt':
      return [frame(OP.voicePromptWrite, [byteFor(VOICE_PROMPT, command.key)])]
    case 'autoOff':
      return [frame(OP.autoOffWrite, [byteFor(AUTO_OFF, command.key)])]
    case 'volumeLimit':
      return [frame(OP.volumeLimitWrite, [byteFor(VOLUME_LIMIT, command.key)])]
    case 'find':
      return [frame(OP.findWrite, perEarbud(command.ringing, 1, 0))]
    case 'touchOff':
      return [frame(OP.touchOffWrite, perEarbud(command.off, 1, 2))]
    case 'touchMap':
      if (command.map.length !== 8) throw new RangeError('a touch map has eight bytes')
      return [frame(OP.touchGesturesWrite, command.map)]
    case 'powerOff':
      return [frame(OP.powerOffWrite, [1])]
    case 'equalizer':
      return bandFrames(command.gains)
  }
}

/**
 * The commands to send, in order, given the last known state. LDAC is the flipper:
 * turning it on first turns off two-device and game mode. Turning those on while LDAC
 * runs is refused. A touch map may not remove every Play/Pause binding.
 */
export function planCommand(command: Command, state: EarbudState): Command[] {
  if (command.kind === 'ldac' && command.on) {
    const steps: Command[] = []
    if (state.multipoint) steps.push({ kind: 'multipoint', on: false })
    if (state.gameMode) steps.push({ kind: 'gameMode', on: false })
    return [...steps, command]
  }
  if ((command.kind === 'multipoint' || command.kind === 'gameMode') && command.on && ldacOn(state)) {
    throw new SafetyError('ldacIsActive')
  }
  if (command.kind === 'touchMap' && !command.map.includes(TOUCH_ACTIONS.play_pause!)) {
    throw new SafetyError('playPauseWouldBeRemoved')
  }
  return [command]
}

/** Only switching the earbuds off asks for confirmation on screen. */
export function requiresConfirmation(command: Command): boolean {
  return command.kind === 'powerOff'
}

/** Eight touch bytes: left single, double, triple, hold, then the right's. */
export function setTouchBinding(map: readonly number[], gesture: number, earbud: Earbud, action: number): number[] {
  const index = (earbud === 'left' ? 0 : 4) + gesture
  return map.map((byte, position) => (position === index ? action : byte))
}
