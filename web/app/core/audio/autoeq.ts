// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { EQ_BANDS_HZ, EQ_Q, GAIN_POSITIONS_DB, snapGain } from '../ef/equalizer'
import { peaking, magnitudeDb } from './biquad'
import { filterResponseDb, type PeqProfile } from './peq'

/**
 * Fits the TW230's 10 fixed bands to a parametric EQ curve. The target is the profile's
 * response at 200 log-spaced points from 20 Hz to 20 kHz. Each band is modelled as a
 * peaking filter with the device's Q. Cascaded filters add in dB, so the fit is a bounded
 * least-squares problem, solved by coordinate descent. The preamp is not fitted: the
 * device sets its own master gain.
 */
export const SAMPLE_RATE = 48_000
export const POINT_COUNT = 200
const RIDGE = 0.01
const SWEEPS = 400

const LOW = GAIN_POSITIONS_DB[0]!
const HIGH = GAIN_POSITIONS_DB[GAIN_POSITIONS_DB.length - 1]!

export function logSpacedFrequencies(count = POINT_COUNT): number[] {
  const low = Math.log10(20)
  const high = Math.log10(20_000)
  return Array.from({ length: count }, (_, index) => 10 ** (low + ((high - low) * index) / (count - 1)))
}

/** Unsnapped band gains in dB, clamped to the device range. */
export function fitBands(profile: PeqProfile): number[] {
  const frequencies = logSpacedFrequencies()
  const target = frequencies.map((frequency) =>
    profile.filters.reduce((total, filter) => total + filterResponseDb(filter, frequency, SAMPLE_RATE), 0),
  )
  const bands = EQ_BANDS_HZ.map((centre) => peaking(centre, 1, EQ_Q, SAMPLE_RATE))
  const basis = frequencies.map((frequency) => bands.map((band) => magnitudeDb(band, frequency, SAMPLE_RATE)))
  return coordinateDescent(basis, target)
}

/** Fits the profile and snaps each band to a slider step the device accepts. */
export function fitCurve(profile: PeqProfile): number[] {
  return fitBands(profile).map(snapGain)
}

export function coordinateDescent(basis: number[][], target: number[]): number[] {
  const bandCount = basis[0]?.length ?? 0
  const gains = Array.from({ length: bandCount }, () => 0)
  const columnNorm = Array.from({ length: bandCount }, (_, band) =>
    basis.reduce((sum, row) => sum + row[band]! * row[band]!, 0) + RIDGE,
  )
  for (let sweep = 0; sweep < SWEEPS; sweep++) {
    let largestStep = 0
    for (let band = 0; band < bandCount; band++) {
      let numerator = 0
      for (let point = 0; point < basis.length; point++) {
        let residual = target[point]!
        for (let other = 0; other < bandCount; other++) {
          if (other !== band) residual -= basis[point]![other]! * gains[other]!
        }
        numerator += basis[point]![band]! * residual
      }
      const updated = Math.min(Math.max(numerator / columnNorm[band]!, LOW), HIGH)
      largestStep = Math.max(largestStep, Math.abs(updated - gains[band]!))
      gains[band] = updated
    }
    if (largestStep < 1e-7) break
  }
  return gains
}
