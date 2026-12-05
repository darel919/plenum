// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

export interface BatterySample {
  /** Milliseconds since the epoch. */
  time: number
  left?: number
  right?: number
  caseLevel?: number
}

export type Cell = 'left' | 'right' | 'caseLevel'

export const DEFAULT_CAPACITY = 500
const MIN_SPAN_MS = 5 * 60 * 1000
const DEFAULT_WINDOW_MS = 2 * 60 * 60 * 1000

/** Recent readings, with a per-cell discharge estimate in percent per hour. */
export class BatteryLog {
  private readonly samples: BatterySample[] = []

  constructor(private readonly capacity = DEFAULT_CAPACITY, initial: BatterySample[] = []) {
    for (const sample of initial) this.record(sample)
  }

  all(): readonly BatterySample[] {
    return this.samples
  }

  /** A reading identical to the previous one is not stored again. */
  record(sample: BatterySample): void {
    const last = this.samples[this.samples.length - 1]
    if (last && last.left === sample.left && last.right === sample.right && last.caseLevel === sample.caseLevel) return
    this.samples.push(sample)
    if (this.samples.length > this.capacity) this.samples.splice(0, this.samples.length - this.capacity)
  }

  /** Positive while draining, negative while charging; undefined until five minutes of readings. */
  dischargeRatePerHour(cell: Cell, windowMs = DEFAULT_WINDOW_MS): number | undefined {
    const newest = this.samples[this.samples.length - 1]?.time
    if (newest === undefined) return undefined
    const points = this.samples
      .filter((sample) => sample[cell] !== undefined && newest - sample.time <= windowMs)
      .map((sample) => ({ hours: (sample.time - newest) / 3_600_000, level: sample[cell] as number }))
    const first = points[0]
    const last = points[points.length - 1]
    if (!first || !last || first.hours >= last.hours || (last.hours - first.hours) * 3_600_000 < MIN_SPAN_MS) {
      return undefined
    }
    return -slope(points)
  }
}

function slope(points: { hours: number; level: number }[]): number {
  const count = points.length
  const meanX = points.reduce((sum, point) => sum + point.hours, 0) / count
  const meanY = points.reduce((sum, point) => sum + point.level, 0) / count
  const covariance = points.reduce((sum, point) => sum + (point.hours - meanX) * (point.level - meanY), 0)
  const variance = points.reduce((sum, point) => sum + (point.hours - meanX) ** 2, 0)
  return variance === 0 ? 0 : covariance / variance
}
