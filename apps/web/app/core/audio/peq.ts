// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import * as biquad from './biquad'

export type FilterKind = 'PK' | 'LS' | 'HS' | 'LP' | 'HP'

export interface PeqFilter {
  kind: FilterKind
  frequency: number
  gainDb: number
  q: number
}

export interface PeqProfile {
  preampDb: number
  filters: PeqFilter[]
}

const KINDS: readonly FilterKind[] = ['PK', 'LS', 'HS', 'LP', 'HP']

export class PeqParseError extends Error {}

/** Magnitude of one filter at a frequency, in dB. */
export function filterResponseDb(filter: PeqFilter, frequency: number, sampleRate: number): number {
  const section = (() => {
    switch (filter.kind) {
      case 'PK': return biquad.peaking(filter.frequency, filter.gainDb, filter.q, sampleRate)
      case 'LS': return biquad.lowShelf(filter.frequency, filter.gainDb, filter.q, sampleRate)
      case 'HS': return biquad.highShelf(filter.frequency, filter.gainDb, filter.q, sampleRate)
      case 'LP': return biquad.lowPass(filter.frequency, filter.q, sampleRate)
      case 'HP': return biquad.highPass(filter.frequency, filter.q, sampleRate)
    }
  })()
  return biquad.magnitudeDb(section, frequency, sampleRate)
}

/**
 * Reads EqualizerAPO / AutoEQ text, such as `Filter 1: ON PK Fc 32 Hz Gain -0.2 dB Q 2.78`.
 * Disabled filters are dropped.
 */
export function parseEqualizerApo(text: string): PeqProfile {
  let preampDb = 0
  const filters: PeqFilter[] = []
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim()
    if (!line || line.startsWith('#') || line.startsWith(';')) continue
    const lower = line.toLowerCase()
    if (lower.startsWith('preamp')) {
      preampDb = numberAfterColon(lower)
    } else if (lower.startsWith('filter')) {
      const filter = parseFilterLine(lower)
      if (filter) filters.push(filter)
    }
  }
  if (filters.length === 0) throw new PeqParseError('no enabled filters found')
  return { preampDb, filters }
}

/** Accepts `[{type, fc, gain, q}]` or `{preamp, filters: [...]}`. */
export function parsePeqJson(text: string): PeqProfile {
  const parsed: unknown = JSON.parse(text)
  const list = Array.isArray(parsed) ? parsed : (parsed as { filters?: unknown }).filters
  const preamp = Array.isArray(parsed) ? 0 : Number((parsed as { preamp?: unknown }).preamp ?? 0)
  if (!Array.isArray(list) || list.length === 0) throw new PeqParseError('no filters in JSON')
  const filters = list.map((entry: Record<string, unknown>) => {
    const kind = String(entry.type ?? '').toUpperCase() as FilterKind
    if (!KINDS.includes(kind)) throw new PeqParseError(`unknown filter type ${String(entry.type)}`)
    return { kind, frequency: Number(entry.fc), gainDb: Number(entry.gain ?? 0), q: Number(entry.q ?? 0.707) }
  })
  return { preampDb: preamp, filters }
}

function numberAfterColon(line: string): number {
  const value = Number.parseFloat(line.slice(line.indexOf(':') + 1))
  if (Number.isNaN(value)) throw new PeqParseError(`not a number: ${line}`)
  return value
}

function parseFilterLine(line: string): PeqFilter | null {
  const tokens = line.split(/\s+/)
  const state = tokens.findIndex((token) => token === 'on' || token === 'off')
  if (state < 0 || state + 1 >= tokens.length) throw new PeqParseError(`malformed line: ${line}`)
  if (tokens[state] === 'off') return null
  const kind = tokens[state + 1]!.toUpperCase() as FilterKind
  if (!KINDS.includes(kind)) throw new PeqParseError(`unknown filter type ${tokens[state + 1]}`)
  const values: Record<string, number> = {}
  for (let index = state + 2; index + 1 < tokens.length; index++) {
    const key = tokens[index]!
    if (key === 'fc' || key === 'gain' || key === 'q') values[key] = Number(tokens[index + 1])
  }
  if (values.fc === undefined || Number.isNaN(values.fc)) throw new PeqParseError(`no Fc in line: ${line}`)
  return { kind, frequency: values.fc, gainDb: values.gain ?? 0, q: values.q ?? 0.707 }
}
