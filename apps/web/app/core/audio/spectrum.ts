// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/** Bars in the microphone spectrum display. */
export const SPECTRUM_BARS = 32

/**
 * Groups FFT bins into `count` bars spaced logarithmically, so each octave gets a similar width.
 * Bins are the bytes from `AnalyserNode.getByteFrequencyData` (0 to 255). Each bar is 0 to 1.
 */
export function spectrumBars(bins: ArrayLike<number>, count = SPECTRUM_BARS): number[] {
  if (bins.length === 0 || count <= 0) return []
  const edge = (index: number): number => Math.round(bins.length ** (index / count))
  return Array.from({ length: count }, (_, bar) => {
    const start = edge(bar)
    const end = Math.max(start + 1, edge(bar + 1))
    let sum = 0
    for (let index = start; index < end; index++) sum += bins[index] ?? 0
    return sum / (end - start) / 255
  })
}
