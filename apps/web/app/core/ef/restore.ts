// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import type { Command } from './commands'
import type { EarbudState } from './state'
import { ldacOn } from './state'

/**
 * The writes that put back every setting a baseline recorded ("panic revert").
 * LDAC goes off before two-device and game mode, and back on last.
 */
export function restoreCommands(baseline: EarbudState): Command[] {
  const commands: Command[] = []
  const ldac = ldacOn(baseline)
  if (baseline.qualityBits !== undefined && ldac === false) {
    commands.push({ kind: 'ldac', on: false, base: baseline.qualityBits })
  }
  if (baseline.noise) commands.push({ kind: 'noise', mode: baseline.noise })
  if (baseline.cancelMode) commands.push({ kind: 'cancelMode', mode: baseline.cancelMode })
  if (baseline.ambient) commands.push({ kind: 'ambient', mode: baseline.ambient })
  if (baseline.gameMode !== undefined) commands.push({ kind: 'gameMode', on: baseline.gameMode })
  if (baseline.multipoint !== undefined) commands.push({ kind: 'multipoint', on: baseline.multipoint })
  if (baseline.voicePrompt) commands.push({ kind: 'voicePrompt', key: baseline.voicePrompt })
  if (baseline.autoOff) commands.push({ kind: 'autoOff', key: baseline.autoOff })
  if (baseline.volumeLimit) commands.push({ kind: 'volumeLimit', key: baseline.volumeLimit })
  if (baseline.ringing) commands.push({ kind: 'find', ringing: baseline.ringing })
  if (baseline.touchOff) commands.push({ kind: 'touchOff', off: baseline.touchOff })
  if (baseline.touchMap) commands.push({ kind: 'touchMap', map: baseline.touchMap })
  if (baseline.qualityBits !== undefined && ldac === true) {
    commands.push({ kind: 'ldac', on: true, base: baseline.qualityBits })
  }
  return commands
}
