// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import earFunAirPro4i from '../../../../../DeviceProfiles/EarFunAirPro4i/manifest.json'
import googleNestMini2 from '../../../../../DeviceProfiles/GoogleNestMini2/manifest.json'

/** PRD §2.1 device capability manifest, read from DeviceProfiles/<device>/manifest.json. */
export interface DeviceCapabilityManifest {
  identity: {
    deviceID: string
    displayName: string
    modelCode: string
    transportType: 'bluetoothDual' | 'googleCast' | 'castStereoPair'
  }
  telemetrySchema: { metrics: string[] }
  controlModules: {
    noiseControlModes: string[]
    eqBands: number
    dspToggles: string[]
    gestureSlots: number
    castRoutingOptions: string[]
  }
  audioPipeline: {
    nativeCodecs: string[]
    supports51AggregateHRTF: boolean
    supportsWidebandMSBC: boolean
    supportsLosslessCastFLAC: boolean
  }
  quirks: HardwareQuirk[]
}

/** Workarounds a driver may declare. Matches HardwareQuirk in apps/macos/Sources/PlenumCore/Device/Manifest/DeviceCapabilityManifest.swift. */
export const HARDWARE_QUIRKS = [
  'ldacDisablesMultipoint',
  'macOsBlocksNativeLdac',
  'hfpDropsToMono',
  'noNativeMacOsCastAudio',
  'gen2OnlyStereoPairing',
] as const

export type HardwareQuirk = (typeof HARDWARE_QUIRKS)[number]

const KNOWN_QUIRKS = new Set<string>(HARDWARE_QUIRKS)

/**
 * Validates the canonical file. An unknown quirk throws, so a typo cannot silently drop a
 * workaround. The shape is trusted after this check; the file is versioned with the code.
 */
export function parseManifests(raw: unknown[]): DeviceCapabilityManifest[] {
  for (const device of raw) {
    const quirks = (device as { quirks?: unknown }).quirks
    if (!Array.isArray(quirks)) throw new Error('device manifest has no quirks array')
    for (const quirk of quirks) {
      if (typeof quirk !== 'string' || !KNOWN_QUIRKS.has(quirk)) {
        throw new Error(`unknown hardware quirk: ${String(quirk)}`)
      }
    }
  }
  // SAFETY: the quirk names were checked above; the remaining fields are fixed by the JSON
  // file that both clients read, and tests/manifest.spec.ts pins them.
  return raw as DeviceCapabilityManifest[]
}

export const DEVICE_MANIFESTS: readonly DeviceCapabilityManifest[] = parseManifests([
  earFunAirPro4i,
  googleNestMini2,
])

/** The registered profile for a model code, or undefined when the model is unsupported. */
export function manifestForModel(modelCode: string): DeviceCapabilityManifest | undefined {
  return DEVICE_MANIFESTS.find((manifest) => manifest.identity.modelCode === modelCode)
}
