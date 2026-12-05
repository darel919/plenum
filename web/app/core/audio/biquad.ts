// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/** Second-order section, RBJ Audio EQ Cookbook forms, normalised so a0 = 1. */
export interface Biquad {
  readonly b0: number
  readonly b1: number
  readonly b2: number
  readonly a1: number
  readonly a2: number
}

function normalised(b0: number, b1: number, b2: number, a0: number, a1: number, a2: number): Biquad {
  return { b0: b0 / a0, b1: b1 / a0, b2: b2 / a0, a1: a1 / a0, a2: a2 / a0 }
}

function terms(frequency: number, gainDb: number, q: number, sampleRate: number) {
  const w = (2 * Math.PI * frequency) / sampleRate
  return { a: 10 ** (gainDb / 40), cosW: Math.cos(w), alpha: Math.sin(w) / (2 * q) }
}

export function peaking(frequency: number, gainDb: number, q: number, sampleRate: number): Biquad {
  const { a, cosW, alpha } = terms(frequency, gainDb, q, sampleRate)
  return normalised(1 + alpha * a, -2 * cosW, 1 - alpha * a, 1 + alpha / a, -2 * cosW, 1 - alpha / a)
}

export function lowShelf(frequency: number, gainDb: number, q: number, sampleRate: number): Biquad {
  const { a, cosW, alpha } = terms(frequency, gainDb, q, sampleRate)
  const twoRootAAlpha = 2 * Math.sqrt(a) * alpha
  return normalised(
    a * (a + 1 - (a - 1) * cosW + twoRootAAlpha),
    2 * a * (a - 1 - (a + 1) * cosW),
    a * (a + 1 - (a - 1) * cosW - twoRootAAlpha),
    a + 1 + (a - 1) * cosW + twoRootAAlpha,
    -2 * (a - 1 + (a + 1) * cosW),
    a + 1 + (a - 1) * cosW - twoRootAAlpha,
  )
}

export function highShelf(frequency: number, gainDb: number, q: number, sampleRate: number): Biquad {
  const { a, cosW, alpha } = terms(frequency, gainDb, q, sampleRate)
  const twoRootAAlpha = 2 * Math.sqrt(a) * alpha
  return normalised(
    a * (a + 1 + (a - 1) * cosW + twoRootAAlpha),
    -2 * a * (a - 1 + (a + 1) * cosW),
    a * (a + 1 + (a - 1) * cosW - twoRootAAlpha),
    a + 1 - (a - 1) * cosW + twoRootAAlpha,
    2 * (a - 1 - (a + 1) * cosW),
    a + 1 - (a - 1) * cosW - twoRootAAlpha,
  )
}

export function lowPass(frequency: number, q: number, sampleRate: number): Biquad {
  const w = (2 * Math.PI * frequency) / sampleRate
  const cosW = Math.cos(w)
  const alpha = Math.sin(w) / (2 * q)
  return normalised((1 - cosW) / 2, 1 - cosW, (1 - cosW) / 2, 1 + alpha, -2 * cosW, 1 - alpha)
}

export function highPass(frequency: number, q: number, sampleRate: number): Biquad {
  const w = (2 * Math.PI * frequency) / sampleRate
  const cosW = Math.cos(w)
  const alpha = Math.sin(w) / (2 * q)
  return normalised((1 + cosW) / 2, -(1 + cosW), (1 + cosW) / 2, 1 + alpha, -2 * cosW, 1 - alpha)
}

/** Magnitude of the section at one frequency, in dB. */
export function magnitudeDb(filter: Biquad, frequency: number, sampleRate: number): number {
  const w = (2 * Math.PI * frequency) / sampleRate
  const numRe = filter.b0 + filter.b1 * Math.cos(w) + filter.b2 * Math.cos(2 * w)
  const numIm = -(filter.b1 * Math.sin(w) + filter.b2 * Math.sin(2 * w))
  const denRe = 1 + filter.a1 * Math.cos(w) + filter.a2 * Math.cos(2 * w)
  const denIm = -(filter.a1 * Math.sin(w) + filter.a2 * Math.sin(2 * w))
  return 10 * Math.log10((numRe ** 2 + numIm ** 2) / (denRe ** 2 + denIm ** 2))
}
