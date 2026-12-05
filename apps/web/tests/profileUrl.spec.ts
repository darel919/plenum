// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import { MAX_PROFILE_BYTES, readProfileText, secureProfileUrl } from '../app/core/audio/profileUrl'

describe('profile links', () => {
  it('accepts https links and trims spaces', () => {
    expect(secureProfileUrl('  https://example.com/profile.txt ').href).toBe('https://example.com/profile.txt')
  })

  it('refuses plain http and other schemes', () => {
    expect(() => secureProfileUrl('http://example.com/profile.txt')).toThrow('Only https://')
    expect(() => secureProfileUrl('file:///tmp/profile.txt')).toThrow('Only https://')
  })

  it('refuses text that is not a link', () => {
    expect(() => secureProfileUrl('not a link')).toThrow('Enter a full https://')
  })
})

describe('profile download', () => {
  it('returns the text of a profile within the limit', async () => {
    const text = await readProfileText(new Response('Filter 1: ON PK Fc 1000 Hz Gain 2 dB Q 1'))
    expect(text).toContain('Filter 1')
  })

  it('refuses a profile larger than the limit', async () => {
    const oversize = new Response('x'.repeat(MAX_PROFILE_BYTES + 1))
    await expect(readProfileText(oversize)).rejects.toThrow('larger than 1 MB')
  })
})
