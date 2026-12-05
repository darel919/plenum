// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import type { EFFrame } from '../app/core/ef/frame'
import { OP } from '../app/core/ef/spec'
import { applyFrame, predictAfter, type EarbudState } from '../app/core/ef/state'
import { commandFrames, planCommand, SafetyError, setTouchBinding } from '../app/core/ef/commands'
import { restoreCommands } from '../app/core/ef/restore'
import { TOUCH_ACTIONS } from '../app/core/ef/values'
import { snapGain, masterGainDb, bandFrames, GAIN_POSITIONS_DB } from '../app/core/ef/equalizer'

const reply = (command: number, payload: number[]): EFFrame => ({ command, payload: Uint8Array.from(payload) })

describe('reply decoding', () => {
  it('decodes battery, case and firmware', () => {
    const state: EarbudState = {}
    applyFrame(state, reply(OP.batteryRead, [80, 78]))
    applyFrame(state, reply(OP.caseBatteryRead, [92]))
    applyFrame(state, reply(OP.firmwareRead, Array.from('V1.0.3', (c) => c.charCodeAt(0))))
    expect(state).toMatchObject({ batteryLeft: 80, batteryRight: 78, caseBattery: 92, firmware: 'V1.0.3' })
  })

  it('rejects impossible battery percentages', () => {
    const state: EarbudState = {}
    applyFrame(state, reply(OP.batteryRead, [250, 40]))
    expect(state.batteryLeft).toBeUndefined()
    expect(state.batteryRight).toBe(40)
  })

  it('maps noise, cancel mode and codec from the spec tables', () => {
    const state: EarbudState = {}
    applyFrame(state, reply(OP.noiseModeRead, [3]))
    applyFrame(state, reply(OP.noiseCancelModeRead, [3]))
    applyFrame(state, reply(OP.audioModeRead, [7]))
    expect(state).toMatchObject({ noise: 'anc', cancelMode: 'wind', codec: 'LDAC' })
  })

  it('reads LDAC from bit four of the quality byte', () => {
    const state: EarbudState = {}
    applyFrame(state, reply(OP.qualityRead, [0b0001_0100]))
    expect(state.qualityBits).toBe(0b0001_0100)
    applyFrame(state, reply(OP.qualityRead, [0]))
    expect(applyFrame(state, reply(OP.qualityRead, [0]))).toBe(false)
  })

  it('decodes the eight touch bytes and ignores a short map', () => {
    const state: EarbudState = {}
    applyFrame(state, reply(OP.touchGesturesRead, [1, 2, 3, 0, 5, 4, 6, 0]))
    expect(state.touchMap).toEqual([1, 2, 3, 0, 5, 4, 6, 0])
    applyFrame(state, reply(OP.touchGesturesRead, [1, 2]))
    expect(state.touchMap).toHaveLength(8)
  })

  it('ignores echoes of writes and unknown codes', () => {
    const state: EarbudState = {}
    expect(applyFrame(state, reply(OP.noiseModeWrite, [3]))).toBe(false)
    expect(applyFrame(state, reply(0x7777, [1]))).toBe(false)
    expect(state.noise).toBeUndefined()
  })
})

describe('command framing', () => {
  it('writes switches as 2 for on and 1 for off', () => {
    expect(commandFrames({ kind: 'gameMode', on: true })[0]!.payload).toEqual(Uint8Array.from([2]))
    expect(commandFrames({ kind: 'multipoint', on: false })[0]!.payload).toEqual(Uint8Array.from([1]))
  })

  it('writes find and touch-off one byte per earbud', () => {
    expect(commandFrames({ kind: 'find', ringing: ['right'] })[0]!.payload).toEqual(Uint8Array.from([0, 1]))
    expect(commandFrames({ kind: 'touchOff', off: ['left'] })[0]!.payload).toEqual(Uint8Array.from([1, 2]))
  })

  it('changes only the LDAC bit of the quality byte', () => {
    expect(commandFrames({ kind: 'ldac', on: true, base: 0b11 })[0]!.payload).toEqual(Uint8Array.from([0b111]))
    expect(commandFrames({ kind: 'ldac', on: false, base: 0b1_0111 })[0]!.payload).toEqual(Uint8Array.from([0b1_0011]))
  })

  it('sends power off as a single one', () => {
    expect(commandFrames({ kind: 'powerOff' })[0]!.payload).toEqual(Uint8Array.from([1]))
  })

  it('refuses a touch map with no Play/Pause binding', () => {
    const empty = new Array(8).fill(0)
    expect(() => planCommand({ kind: 'touchMap', map: empty }, {})).toThrow(SafetyError)
    const withPlay = setTouchBinding(empty, 1, 'right', TOUCH_ACTIONS.play_pause!)
    expect(planCommand({ kind: 'touchMap', map: withPlay }, {})).toHaveLength(1)
  })

  it('places each gesture binding on the right byte', () => {
    const map = setTouchBinding(new Array(8).fill(0), 3, 'right', TOUCH_ACTIONS.next!)
    expect(map[7]).toBe(TOUCH_ACTIONS.next)
  })
})

describe('LDAC flip and conflicts', () => {
  it('turns off two-device and game mode before enabling LDAC', () => {
    const state: EarbudState = { multipoint: true, gameMode: true, qualityBits: 0 }
    expect(planCommand({ kind: 'ldac', on: true, base: 0 }, state)).toEqual([
      { kind: 'multipoint', on: false },
      { kind: 'gameMode', on: false },
      { kind: 'ldac', on: true, base: 0 },
    ])
  })

  it('refuses two-device and game mode while LDAC is on', () => {
    const state: EarbudState = { qualityBits: 4 }
    expect(() => planCommand({ kind: 'multipoint', on: true }, state)).toThrow(SafetyError)
    expect(() => planCommand({ kind: 'gameMode', on: true }, state)).toThrow(SafetyError)
    expect(planCommand({ kind: 'gameMode', on: false }, state)).toHaveLength(1)
  })

  it('predicts the LDAC bit before the earbuds confirm it', () => {
    expect(predictAfter({ qualityBits: 0 }, { kind: 'ldac', on: true, base: 0 }).qualityBits).toBe(4)
  })
})

describe('restore plan', () => {
  it('restores readable settings and keeps LDAC after two-device and game mode', () => {
    const baseline: EarbudState = { noise: 'ambient', ambient: 'natural', qualityBits: 4, multipoint: false }
    const commands = restoreCommands(baseline)
    expect(commands).toContainEqual({ kind: 'noise', mode: 'ambient' })
    expect(commands.at(-1)).toEqual({ kind: 'ldac', on: true, base: 4 })
    expect(commands.findIndex((c) => c.kind === 'multipoint')).toBeLessThan(commands.length - 1)
  })

  it('restores nothing from an empty baseline', () => {
    expect(restoreCommands({})).toEqual([])
  })
})

describe('equalizer encoding', () => {
  it('snaps gains to the 21 device steps', () => {
    expect(snapGain(3.3)).toBe(3.5)
    expect(snapGain(-7)).toBe(-6)
    expect(snapGain(5.6)).toBe(6)
  })

  it('takes the master gain from the highest step', () => {
    expect(masterGainDb(new Array(10).fill(0))).toBe(-11)
    expect(masterGainDb([0, 0, 0, 0, 0, 0, 0, 0, 0, 6])).toBe(-14)
    expect(masterGainDb([0, 0, 0, 0, 0, 0, 0, 0, 0, 3.5])).toBe(-11.5)
  })

  it('rejects gains that are not device steps', () => {
    expect(() => bandFrames(new Array(10).fill(0.25))).toThrow(RangeError)
    expect(GAIN_POSITIONS_DB).toHaveLength(21)
  })
})

describe('predicted state', () => {
  it('leaves state alone for reads and power off', () => {
    const state: EarbudState = { noise: 'off' }
    expect(predictAfter(state, { kind: 'read', opcode: OP.noiseModeRead })).toEqual(state)
    expect(predictAfter(state, { kind: 'powerOff' })).toEqual(state)
  })

  it('predicts the value a write would set', () => {
    expect(predictAfter({}, { kind: 'noise', mode: 'anc' }).noise).toBe('anc')
  })
})
