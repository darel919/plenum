// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import TestSupport
import Testing

@testable import GoogleNestMini2

struct FLACEncoderTests {
    @Test func crc8MatchesPublishedCheckValue() {
        #expect(FLACChecksum.crc8(Array("123456789".utf8)) == 0xF4)
    }

    @Test func crc16MatchesPublishedCheckValue() {
        #expect(RepoFixtures.hex(FLACChecksum.crc16Bytes(Array("123456789".utf8))) == "fee8")
    }

    @Test func codedFrameNumbersUseUTF8Lengths() {
        #expect(FLACChecksum.codedNumber(0) == [0x00])
        #expect(FLACChecksum.codedNumber(127) == [0x7F])
        #expect(RepoFixtures.hex(FLACChecksum.codedNumber(128)) == "c280")
        #expect(RepoFixtures.hex(FLACChecksum.codedNumber(2047)) == "dfbf")
    }

    /// Reference frame from an independent Python encoder: 16 stereo samples, left `i`, right `-i`.
    /// FLAC requires blocks of at least 16 samples except for the last frame.
    @Test func stereoFrameMatchesReferenceBytes() throws {
        var encoder = try FLACEncoder(sampleRate: 48_000, channels: 2, bitsPerSample: 16, blockSize: 16)
        let frame = try encoder.encodeFrame((0..<16).flatMap { [Int32($0), -Int32($0)] })
        #expect(
            RepoFixtures.hex(frame)
                == "fff86018000f34020000000100020003000400050006000700080009000a000b000c000d000e000f020000fffffffefffdfffcfffbfffafff9fff8fff7fff6fff5fff4fff3fff2fff1f36a"
        )
    }

    @Test func frameNumberAdvancesWithEachFrame() throws {
        var encoder = try FLACEncoder(sampleRate: 48_000, channels: 2, bitsPerSample: 16, blockSize: 16)
        _ = try encoder.encodeFrame([Int32](repeating: 0, count: 32))
        let second = try encoder.encodeFrame([Int32](repeating: 0, count: 32))
        #expect(second[4] == 0x01)
    }

    /// STREAMINFO for 96 kHz stereo 24-bit with 4096-sample blocks, worked out from the spec.
    @Test func streamHeaderDescribesHighResolutionStereo() throws {
        let encoder = try FLACEncoder(sampleRate: 96_000, channels: 2, bitsPerSample: 24)
        let expected = "664c61438000002210001000000000000000177003700000000000000000000000000000000000000000"
        #expect(RepoFixtures.hex(encoder.streamHeader()) == expected)
    }

    @Test func rejectsBlocksShorterThanFLACAllows() {
        #expect(throws: FLACError.unsupportedBlockSize(2)) {
            try FLACEncoder(sampleRate: 48_000, channels: 2, bitsPerSample: 16, blockSize: 2)
        }
    }

    @Test func rejectsFormatsOutsideWhatItWrites() {
        #expect(throws: FLACError.unsupportedChannels(6)) {
            try FLACEncoder(sampleRate: 48_000, channels: 6, bitsPerSample: 16)
        }
        #expect(throws: FLACError.unsupportedBitDepth(32)) {
            try FLACEncoder(sampleRate: 48_000, channels: 2, bitsPerSample: 32)
        }
    }

    @Test func rejectsFramesOfTheWrongLength() throws {
        var encoder = try FLACEncoder(sampleRate: 48_000, channels: 2, bitsPerSample: 16, blockSize: 16)
        #expect(throws: FLACError.wrongFrameLength(3)) {
            try encoder.encodeFrame([1, 2, 3])
        }
    }
}
