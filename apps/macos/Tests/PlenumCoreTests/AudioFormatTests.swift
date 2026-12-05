// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import Testing

@testable import PlenumCore

struct BiquadTests {
    @Test func peakingFilterHitsItsGainAtCentre() {
        let filter = Biquad.peaking(frequency: 1000, gainDb: 4, q: 0.7, sampleRate: 48_000)
        #expect(abs(filter.magnitudeDb(atFrequency: 1000, sampleRate: 48_000) - 4) < 0.01)
        #expect(abs(filter.magnitudeDb(atFrequency: 20, sampleRate: 48_000)) < 0.05)
    }

    @Test func shelvesReachTheirGainAtTheEnds() {
        let low = Biquad.lowShelf(frequency: 200, gainDb: -5, q: 0.7, sampleRate: 48_000)
        let high = Biquad.highShelf(frequency: 4000, gainDb: 3, q: 0.7, sampleRate: 48_000)
        #expect(abs(low.magnitudeDb(atFrequency: 20, sampleRate: 48_000) + 5) < 0.05)
        #expect(abs(high.magnitudeDb(atFrequency: 20_000, sampleRate: 48_000) - 3) < 0.2)
    }

    @Test func passFiltersAreAttenuatedOnTheOtherSide() {
        let low = Biquad.lowPass(frequency: 1000, q: 0.707, sampleRate: 48_000)
        #expect(low.magnitudeDb(atFrequency: 100, sampleRate: 48_000) > -0.5)
        #expect(low.magnitudeDb(atFrequency: 10_000, sampleRate: 48_000) < -20)
    }
}

struct PEQParserTests {
    @Test func parsesEqualizerAPOText() throws {
        let text = """
            Preamp: -6.2 dB
            Filter 1: ON PK Fc 32 Hz Gain -0.2 dB Q 2.78
            Filter 2: OFF PK Fc 1000 Hz Gain 3 dB Q 1
            Filter 3: ON LS Fc 105 Hz Gain 6.0 dB Q 0.7
            """
        let profile = try PEQParser.parse(text: text)
        #expect(profile.preampDb == -6.2)
        #expect(profile.filters.count == 2)
        #expect(profile.filters[0] == PEQFilter(kind: .peak, frequency: 32, gainDb: -0.2, q: 2.78))
        #expect(profile.filters[1].kind == .lowShelf)
    }

    @Test func parsesJSONFilterList() throws {
        let json = #"[{"type":"PK","fc":1000,"gain":2,"q":1.4}]"#
        let profile = try PEQParser.parse(json: Data(json.utf8))
        #expect(profile.filters == [PEQFilter(kind: .peak, frequency: 1000, gainDb: 2, q: 1.4)])
    }

    @Test func rejectsUnknownFilterTypes() {
        #expect(throws: PEQParseError.unknownType("xx")) {
            try PEQParser.parse(text: "Filter 1: ON XX Fc 100 Hz Gain 1 dB Q 1")
        }
    }

    @Test func rejectsProfilesWithNoEnabledFilters() {
        #expect(throws: PEQParseError.noEnabledFilters) {
            try PEQParser.parse(text: "Filter 1: OFF PK Fc 100 Hz Gain 1 dB Q 1")
        }
    }
}
