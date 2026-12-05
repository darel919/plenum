// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i
@testable import GoogleNestMini2
@testable import PlenumCore

struct HUDLayoutTests {
    @Test func earFunShowsEveryEarbudSectionItsManifestDeclares() {
        let sections = HUDLayout.sections(for: EarFunProfile.manifest)
        #expect(sections == [.battery, .noise, .bento, .equalizer, .touch, .device])
    }

    @Test func speakerShowsOnlyItsVolumeControl() {
        #expect(HUDLayout.sections(for: NestProfile.manifest) == [.speakerVolume])
    }

    @Test func droppingAGestureSlotRemovesTheTouchSection() {
        var manifest = EarFunProfile.manifest
        manifest.controlModules.gestureSlots = 0
        #expect(!HUDLayout.sections(for: manifest).contains(.touch))
    }

    @Test func noEqualizerBandsRemovesTheEqualizerSection() {
        var manifest = EarFunProfile.manifest
        manifest.controlModules.eqBands = 0
        #expect(!HUDLayout.sections(for: manifest).contains(.equalizer))
    }

    @Test func noNoiseModesRemovesTheNoiseSection() {
        var manifest = EarFunProfile.manifest
        manifest.controlModules.noiseControlModes = []
        #expect(!HUDLayout.sections(for: manifest).contains(.noise))
    }
}
