// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import TestSupport
import Testing

@testable import EarFunAirPro4i

/// Golden bytes from tools/generate_test_vectors.py, an independent reference encoder.
struct ProtocolVectorTests {
    private static func vectors() throws -> [String: Any] {
        try RepoFixtures.json("DeviceProfiles/EarFunAirPro4i/test-vectors.json")
    }

    @Test func encodesEveryReferenceFrame() throws {
        let entries = try #require(try Self.vectors()["encode"] as? [[String: String]])
        #expect(entries.count == 4)
        for entry in entries {
            let frame = try EFFrame(
                command: UInt16(entry["command"]!, radix: 16)!,
                payload: RepoFixtures.bytes(hex: entry["payload"]!)
            )
            #expect(RepoFixtures.hex(frame.encoded()) == entry["hex"], "\(entry["name"] ?? "")")
        }
    }

    @Test func equalizerBandFramesMatchReference() throws {
        let block = try #require((try Self.vectors()["equalizerBands"] as? [[String: Any]])?.first)
        let gains = try #require(block["gainsDb"] as? [Double])
        let masterDb = try #require(block["masterDb"] as? Double)
        let expected = try #require(block["frames"] as? [String])
        let curve = try EqualizerCurve(gainsDb: gains)
        #expect(curve.masterGainDb == masterDb)
        let actual = try curve.bandFrames().map { RepoFixtures.hex($0.encoded()) }
        #expect(actual == expected)
    }

    @Test func parserReproducesReferenceFrames() throws {
        let cases = try #require(try Self.vectors()["parse"] as? [[String: Any]])
        for testCase in cases {
            var parser = EFStreamParser()
            let input = RepoFixtures.bytes(hex: try #require(testCase["input"] as? String))
            let expected = try #require(testCase["frames"] as? [[String: String]])
            let frames = parser.feed(input)
            #expect(frames.count == expected.count, "\(testCase["name"] ?? "")")
            for (frame, want) in zip(frames, expected) {
                #expect(frame.code == want["command"])
                #expect(RepoFixtures.hex(frame.payload) == want["payload"])
            }
        }
    }

    @Test func parserHoldsSplitFramesUntilComplete() throws {
        let frame = try EFFrame(command: 0x2085, payload: [3])
        var parser = EFStreamParser()
        #expect(parser.feed(Array(frame.encoded().prefix(3))).isEmpty)
        #expect(parser.feed(Array(frame.encoded().dropFirst(3))) == [frame])
        #expect(parser.pendingByteCount == 0)
    }

    @Test func checksumIsLengthPlusPayloadModulo256() {
        #expect(EFFrame.checksum(for: []) == 0)
        #expect(EFFrame.checksum(for: [0xFF, 0x02]) == 0x03)
    }

    @Test func rejectsOversizedPayload() {
        #expect(throws: EFFrameError.payloadTooLong(256)) {
            try EFFrame(command: 0x1010, payload: Array(repeating: 0, count: 256))
        }
    }
}
