// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { encodeFrame, type EFFrame } from './frame'
import { OP, PROTOCOL } from './spec'

/** The TW230's 10-band hardware EQ, from the spec's equalizer block. */
export const EQ = PROTOCOL.equalizer
export const EQ_BANDS_HZ: readonly number[] = EQ.bandsHz
export const EQ_Q: number = EQ.q
export const GAIN_POSITIONS_DB: readonly number[] = EQ.gainPositions
export const MASTER_BY_PEAK_DB: readonly number[] = EQ.masterGainByPeakDb

/** Snaps a gain to the nearest of the 21 slider steps the device accepts. */
export function snapGain(gainDb: number): number {
  let best = GAIN_POSITIONS_DB[0]!
  for (const step of GAIN_POSITIONS_DB) {
    if (Math.abs(step - gainDb) < Math.abs(best - gainDb)) best = step
  }
  return best
}

export function stepIndex(gainDb: number): number {
  const index = GAIN_POSITIONS_DB.indexOf(gainDb)
  if (index < 0) throw new RangeError(`${gainDb} dB is not a device step`)
  return index
}

/** Master gain: picked by the highest step on the curve (flat reads index 10). */
export function masterGainDb(gainsDb: readonly number[]): number {
  const highest = Math.max(...gainsDb.map(stepIndex))
  return MASTER_BY_PEAK_DB[highest] ?? MASTER_BY_PEAK_DB[10]!
}

function signed16(scaled: number): number[] {
  const value = Math.round(scaled) & 0xffff
  return [value >> 8, value & 0xff]
}

function unsigned16(scaled: number): number[] {
  const value = Math.trunc(scaled) & 0xffff
  return [value >> 8, value & 0xff]
}

/** One `EF 20 95` frame per band, each carrying the curve's master gain. */
export function bandFrames(gainsDb: readonly number[]): EFFrame[] {
  if (gainsDb.length !== EQ_BANDS_HZ.length) throw new RangeError('one gain per band is required')
  const master = masterGainDb(gainsDb)
  const count = EQ_BANDS_HZ.length
  return gainsDb.map((gain, index) => {
    stepIndex(gain)
    const payload = [
      count,
      index + 1,
      ...signed16(master * EQ.gainScale),
      ...unsigned16(EQ_BANDS_HZ[index]! * EQ.frequencyScale),
      ...signed16(gain * EQ.gainScale),
      ...unsigned16(EQ_Q * EQ.qScale),
    ]
    return { command: OP.equalizerWrite, payload: Uint8Array.from(payload) }
  })
}

export function bandFrameBytes(gainsDb: readonly number[]): Uint8Array[] {
  return bandFrames(gainsDb).map((frame) => encodeFrame(frame.command, frame.payload))
}
