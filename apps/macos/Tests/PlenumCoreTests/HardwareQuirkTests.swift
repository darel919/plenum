// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import Testing

@testable import PlenumCore

struct HardwareQuirkTests {
    @Test func unknownQuirkNameFailsToDecode() {
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(HardwareQuirk.self, from: Data("\"gen3Stereo\"".utf8))
        }
    }
}
