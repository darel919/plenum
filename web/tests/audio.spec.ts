// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import * as biquad from '../app/core/audio/biquad'
import { parseEqualizerApo, parsePeqJson, PeqParseError } from '../app/core/audio/peq'
import { fitBands, fitCurve } from '../app/core/audio/autoeq'
import { EQ_BANDS_HZ, GAIN_POSITIONS_DB } from '../app/core/ef/equalizer'
import { BatteryLog } from '../app/core/battery'

const RATE = 48_000

describe('biquad responses', () => {
  it('a peaking filter reaches its gain at the centre frequency', () => {
    const filter = biquad.peaking(1000, 4, 0.7, RATE)
    expect(biquad.magnitudeDb(filter, 1000, RATE)).toBeCloseTo(4, 2)
    expect(Math.abs(biquad.magnitudeDb(filter, 20, RATE))).toBeLessThan(0.05)
  })

  it('shelves reach their gain at the far end of the band', () => {
    expect(biquad.magnitudeDb(biquad.lowShelf(200, -5, 0.7, RATE), 20, RATE)).toBeCloseTo(-5, 1)
    expect(biquad.magnitudeDb(biquad.highShelf(4000, 3, 0.7, RATE), 20_000, RATE)).toBeCloseTo(3, 0)
  })

  it('a low-pass attenuates above its corner', () => {
    const filter = biquad.lowPass(1000, 0.707, RATE)
    expect(biquad.magnitudeDb(filter, 100, RATE)).toBeGreaterThan(-0.5)
    expect(biquad.magnitudeDb(filter, 10_000, RATE)).toBeLessThan(-20)
  })
})

describe('PEQ import', () => {
  it('reads EqualizerAPO text and skips disabled filters', () => {
    const profile = parseEqualizerApo([
      'Preamp: -6.2 dB',
      'Filter 1: ON PK Fc 32 Hz Gain -0.2 dB Q 2.78',
      'Filter 2: OFF PK Fc 1000 Hz Gain 3 dB Q 1',
      'Filter 3: ON LS Fc 105 Hz Gain 6.0 dB Q 0.7',
    ].join('\n'))
    expect(profile.preampDb).toBe(-6.2)
    expect(profile.filters).toEqual([
      { kind: 'PK', frequency: 32, gainDb: -0.2, q: 2.78 },
      { kind: 'LS', frequency: 105, gainDb: 6, q: 0.7 },
    ])
  })

  it('reads a JSON filter list', () => {
    const profile = parsePeqJson('[{"type":"PK","fc":1000,"gain":2,"q":1.4}]')
    expect(profile.filters).toEqual([{ kind: 'PK', frequency: 1000, gainDb: 2, q: 1.4 }])
  })

  it('rejects unknown types and empty profiles', () => {
    expect(() => parseEqualizerApo('Filter 1: ON XX Fc 100 Hz Gain 1 dB Q 1')).toThrow(PeqParseError)
    expect(() => parseEqualizerApo('Filter 1: OFF PK Fc 100 Hz Gain 1 dB Q 1')).toThrow('no enabled filters')
  })
})

describe('10-band fit', () => {
  it('recovers a single band boost on its own band', () => {
    const gains = fitBands({ preampDb: 0, filters: [{ kind: 'PK', frequency: 1000, gainDb: 4, q: 0.7 }] })
    const index = EQ_BANDS_HZ.indexOf(1000)
    expect(Math.abs(gains[index]! - 4)).toBeLessThan(0.6)
    expect(Math.abs(gains[0]!)).toBeLessThan(0.6)
  })

  it('keeps every fitted gain inside the device range', () => {
    const gains = fitBands({ preampDb: 0, filters: [{ kind: 'LS', frequency: 100, gainDb: 20, q: 0.7 }] })
    expect(gains.every((gain) => gain >= -6 && gain <= 6)).toBe(true)
  })

  it('snaps the fitted curve to device steps', () => {
    const gains = fitCurve({ preampDb: 0, filters: [{ kind: 'PK', frequency: 4000, gainDb: -3, q: 1 }] })
    expect(gains.every((gain) => GAIN_POSITIONS_DB.includes(gain))).toBe(true)
  })
})

describe('battery log', () => {
  const minute = 60_000
  const now = Date.UTC(2026, 11, 5, 12)

  it('estimates discharge in percent per hour', () => {
    const log = new BatteryLog()
    log.record({ time: now - 60 * minute, left: 90 })
    log.record({ time: now - 30 * minute, left: 85 })
    log.record({ time: now, left: 80 })
    expect(log.dischargeRatePerHour('left')).toBeCloseTo(10, 0)
  })

  it('needs five minutes of readings before it estimates', () => {
    const log = new BatteryLog()
    log.record({ time: now - 2 * minute, left: 90 })
    log.record({ time: now, left: 89 })
    expect(log.dischargeRatePerHour('left')).toBeUndefined()
  })

  it('skips repeats and caps the history', () => {
    const log = new BatteryLog(3)
    for (let step = 0; step < 6; step++) log.record({ time: now + step * minute, left: 80 - step })
    log.record({ time: now + 6 * minute, left: 74 })
    expect(log.all()).toHaveLength(3)
  })
})
