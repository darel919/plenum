// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import { describe, expect, it } from 'vitest'
import { DEVICE_MANIFESTS, manifestForModel, parseManifests } from '../app/core/device/manifest'

describe('device capability manifests', () => {
  it('resolves EarFun by model code and declares its LDAC quirk', () => {
    const earFun = manifestForModel('TW230')
    expect(earFun?.identity.transportType).toBe('bluetoothDual')
    expect(earFun?.quirks).toContain('ldacDisablesMultipoint')
  })

  it('resolves the Nest Mini and declares lossless FLAC and the Cast quirk', () => {
    const nest = manifestForModel('Google Nest Mini')
    expect(nest?.identity.transportType).toBe('googleCast')
    expect(nest?.audioPipeline.supportsLosslessCastFLAC).toBe(true)
    expect(nest?.quirks).toContain('noNativeMacOsCastAudio')
  })

  it('returns nothing for an unsupported model', () => {
    expect(manifestForModel('Unknown')).toBeUndefined()
    expect(DEVICE_MANIFESTS).toHaveLength(2)
  })

  it('refuses an unknown quirk rather than dropping it', () => {
    expect(() => parseManifests([{ quirks: ['gen3Stereo'] }])).toThrow('unknown hardware quirk: gen3Stereo')
  })
})
