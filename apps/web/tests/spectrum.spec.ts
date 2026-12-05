// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import { SPECTRUM_BARS, spectrumBars } from '../app/core/audio/spectrum'

describe('microphone spectrum', () => {
  it('returns the requested number of bars, each between 0 and 1', () => {
    const bars = spectrumBars(new Uint8Array(1024).fill(128), 16)
    expect(bars).toHaveLength(16)
    for (const bar of bars) {
      expect(bar).toBeGreaterThanOrEqual(0)
      expect(bar).toBeLessThanOrEqual(1)
    }
  })

  it('shows silence as zero and full scale as one', () => {
    expect(spectrumBars(new Uint8Array(1024), 8).every((bar) => bar === 0)).toBe(true)
    expect(spectrumBars(new Uint8Array(1024).fill(255), 8).every((bar) => bar === 1)).toBe(true)
  })

  it('lights only the bar that holds a single loud bin', () => {
    const bins = new Uint8Array(1024)
    bins[400] = 255
    const lit = spectrumBars(bins, SPECTRUM_BARS).filter((bar) => bar > 0)
    expect(lit).toHaveLength(1)
  })

  it('returns no bars for empty input or a zero bar count', () => {
    expect(spectrumBars(new Uint8Array(0), 8)).toEqual([])
    expect(spectrumBars(new Uint8Array(1024), 0)).toEqual([])
  })
})
