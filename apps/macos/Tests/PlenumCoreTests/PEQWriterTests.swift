// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore
import Testing

struct PEQWriterTests {
    @Test func writtenTextReadsBackToTheSameProfile() throws {
        let profile = PEQProfile(
            preampDb: -2.5,
            filters: [
                PEQFilter(kind: .peak, frequency: 31.5, gainDb: -1.5, q: 0.7),
                PEQFilter(kind: .lowShelf, frequency: 105, gainDb: 3, q: 0.7),
            ])
        let parsed = try PEQParser.parse(text: PEQWriter.text(for: profile))
        #expect(parsed == profile)
    }
}
