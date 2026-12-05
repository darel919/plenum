// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import spec from '../../../../../DeviceProfiles/EarFunAirPro4i/spec.json'

/** Canonical TW230 protocol, shared with the macOS client (DeviceProfiles/EarFunAirPro4i/spec.json). */
export const PROTOCOL = spec

export type Earbud = 'left' | 'right'
export const EARBUDS: readonly Earbud[] = ['left', 'right']

interface CommandEntry {
  read?: string
  write?: string
}

const commands = spec.commands as Record<string, CommandEntry>

function codeOf(name: string, kind: 'read' | 'write'): number {
  const code = commands[name]?.[kind]
  if (!code) throw new Error(`protocol spec has no ${kind} code for ${name}`)
  return Number.parseInt(code, 16)
}

/**
 * Every command code this client may send. Anything not listed here is never written,
 * so factory reset, renaming and device-list reads have no path to the radio.
 */
export const OP = {
  firmwareRead: codeOf('firmwareVersion', 'read'),
  batteryRead: codeOf('battery', 'read'),
  caseBatteryRead: codeOf('caseBattery', 'read'),
  audioModeRead: codeOf('audioMode', 'read'),
  powerOffWrite: codeOf('powerOff', 'write'),
  gameModeRead: codeOf('gameMode', 'read'),
  gameModeWrite: codeOf('gameMode', 'write'),
  findRead: codeOf('find', 'read'),
  findWrite: codeOf('find', 'write'),
  touchOffRead: codeOf('touchOff', 'read'),
  touchOffWrite: codeOf('touchOff', 'write'),
  touchGesturesRead: codeOf('touchGestures', 'read'),
  touchGesturesWrite: codeOf('touchGestures', 'write'),
  noiseModeRead: codeOf('noiseMode', 'read'),
  noiseModeWrite: codeOf('noiseMode', 'write'),
  equalizerWrite: codeOf('equalizerBand', 'write'),
  qualityRead: codeOf('quality', 'read'),
  qualityWrite: codeOf('quality', 'write'),
  voicePromptRead: codeOf('voicePromptVolume', 'read'),
  voicePromptWrite: codeOf('voicePromptVolume', 'write'),
  autoOffRead: codeOf('autoOff', 'read'),
  autoOffWrite: codeOf('autoOff', 'write'),
  multipointRead: codeOf('multipoint', 'read'),
  multipointWrite: codeOf('multipoint', 'write'),
  ambientModeRead: codeOf('ambientMode', 'read'),
  ambientModeWrite: codeOf('ambientMode', 'write'),
  noiseCancelModeRead: codeOf('noiseCancelMode', 'read'),
  noiseCancelModeWrite: codeOf('noiseCancelMode', 'write'),
  volumeLimitRead: codeOf('volumeLimit', 'read'),
  volumeLimitWrite: codeOf('volumeLimit', 'write'),
} as const

export type OpName = keyof typeof OP

/** Read codes, used for the connect-time refresh and the hex console's Read All. */
export const READ_ON_CONNECT: readonly number[] = [
  OP.firmwareRead, OP.batteryRead, OP.caseBatteryRead, OP.audioModeRead, OP.gameModeRead,
  OP.multipointRead, OP.qualityRead, OP.noiseModeRead, OP.noiseCancelModeRead, OP.ambientModeRead,
  OP.voicePromptRead, OP.autoOffRead, OP.volumeLimitRead, OP.findRead, OP.touchOffRead, OP.touchGesturesRead,
]

/** The write opcode's read-back, so a write can be checked after the delay. */
export const VERIFYING_READ: Readonly<Partial<Record<number, number>>> = {
  [OP.gameModeWrite]: OP.gameModeRead,
  [OP.findWrite]: OP.findRead,
  [OP.touchOffWrite]: OP.touchOffRead,
  [OP.touchGesturesWrite]: OP.touchGesturesRead,
  [OP.noiseModeWrite]: OP.noiseModeRead,
  [OP.qualityWrite]: OP.qualityRead,
  [OP.voicePromptWrite]: OP.voicePromptRead,
  [OP.autoOffWrite]: OP.autoOffRead,
  [OP.multipointWrite]: OP.multipointRead,
  [OP.ambientModeWrite]: OP.ambientModeRead,
  [OP.noiseCancelModeWrite]: OP.noiseCancelModeRead,
  [OP.volumeLimitWrite]: OP.volumeLimitRead,
}

export const TIMING = {
  readTimeoutMs: spec.transport.readTimeoutMs,
  frameGapMs: spec.transport.frameGapMs,
  writeVerifyDelayMs: spec.transport.writeVerifyDelayMs,
}

export const SWITCH = spec.switch as { on: number; off: number }
