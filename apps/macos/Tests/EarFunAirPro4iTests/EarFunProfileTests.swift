// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore
import TestSupport
import Testing

@testable import EarFunAirPro4i

struct EarFunProfileTests {
    @Test func matchesCanonicalJSON() throws {
        let canonical = try JSONDecoder().decode(
            DeviceCapabilityManifest.self, from: RepoFixtures.data("DeviceProfiles/EarFunAirPro4i/manifest.json")
        )
        #expect(canonical == EarFunProfile.manifest)
    }

    @Test func declaresLDACFlipperQuirks() {
        let earFun = EarFunProfile.manifest
        #expect(earFun.has(.ldacDisablesMultipoint))
        #expect(earFun.has(.macOsBlocksNativeLdac))
        #expect(!earFun.has(.noNativeMacOsCastAudio))
    }
}
