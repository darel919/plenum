// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore
import TestSupport
import Testing

@testable import GoogleNestMini2

struct NestProfileTests {
    @Test func matchesCanonicalJSON() throws {
        let canonical = try JSONDecoder().decode(
            DeviceCapabilityManifest.self, from: RepoFixtures.data("DeviceProfiles/GoogleNestMini2/manifest.json")
        )
        #expect(canonical == NestProfile.manifest)
    }

    @Test func declaresCastQuirksAndLosslessFLAC() {
        let nest = NestProfile.manifest
        #expect(nest.identity.transportType == .googleCast)
        #expect(nest.has(.noNativeMacOsCastAudio))
        #expect(nest.audioPipeline.supportsLosslessCastFLAC)
        #expect(!nest.has(.ldacDisablesMultipoint))
    }

    @Test func advertisedModelResolvesToItsProfile() throws {
        let identity = try #require(CastDeviceIdentity.parse(txt: ["id": "u", "fn": "Den", "md": "Google Nest Mini"]))
        #expect(identity.manifest == NestProfile.manifest)
        let unknown = try #require(CastDeviceIdentity.parse(txt: ["id": "u", "fn": "Den", "md": "Chromecast"]))
        #expect(unknown.manifest == nil)
    }

    @Test func identifiesBluetoothAudioName() {
        #expect(NestProfile.matchesBluetoothAudioOutput(name: "Darrell’s Nest Mini 2"))
        #expect(!NestProfile.matchesBluetoothAudioOutput(name: "Darrell’s AirPods Pro"))
    }
}
