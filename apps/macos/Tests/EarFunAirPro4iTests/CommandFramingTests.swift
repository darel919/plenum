// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i

struct CommandFramingTests {
    private func frames(_ command: EarbudCommand) throws -> [[UInt8]] {
        try command.frames().map { $0.encoded() }
    }

    @Test func readsHaveNoPayload() throws {
        #expect(try frames(.read(.firmwareRead)) == [[0xEF, 0x10, 0x10, 0x00, 0x00, 0xFE]])
    }

    @Test func noiseWritesOneByte() throws {
        #expect(try frames(.setNoise(.anc)) == [[0xEF, 0x20, 0x85, 0x01, 0x03, 0x04, 0xFE]])
    }

    @Test func switchesUseTwoForOnAndOneForOff() throws {
        #expect(try frames(.setGameMode(true)).first?[4] == 2)
        #expect(try frames(.setMultipoint(false)).first?[4] == 1)
    }

    @Test func findWritesOneByteEachEarbud() throws {
        let payload = try frames(.setFind([.right])).first.map { Array($0[4..<6]) }
        #expect(payload == [0, 1])
    }

    @Test func touchOffWritesOffOrOnPerEarbud() throws {
        let payload = try frames(.setTouchOff([.left])).first.map { Array($0[4..<6]) }
        #expect(payload == [1, 2])
    }

    @Test func ldacSetsOnlyBitFour() throws {
        #expect(try EFFrame.encodedPayload(of: .setLDAC(true, base: 0b0000_0011)) == [0b0000_0111])
        #expect(try EFFrame.encodedPayload(of: .setLDAC(false, base: 0b0001_0111)) == [0b0001_0011])
    }

    @Test func powerOffSendsOne() throws {
        #expect(try EFFrame.encodedPayload(of: .powerOff) == [1])
        #expect(try EFFrame.encodedPayload(of: .setAutoOff(.never)) == [255])
    }

    @Test func equalizerIsTenBandFrames() throws {
        let curve = try EqualizerCurve.snapped(Array(repeating: 0, count: 10))
        let all = try EarbudCommand.equalizer(curve).frames()
        #expect(all.count == 10)
        #expect(all.allSatisfy { $0.command == Opcode.equalizerWrite.rawValue })
    }

    @Test func rejectsGainsOffTheDeviceSteps() {
        #expect(throws: EqualizerError.invalidGains) {
            try EqualizerCurve(gainsDb: Array(repeating: 0.25, count: 10))
        }
    }

    @Test func snapsGainsToNearestStep() throws {
        let curve = try EqualizerCurve.snapped([3.3, -7, 0.2, 0, 0, 0, 0, 0, 0, 5.6])
        #expect(curve.gainsDb == [3.5, -6, 0, 0, 0, 0, 0, 0, 0, 6])
    }

    @Test func masterGainFollowsHighestPosition() throws {
        #expect(try EqualizerCurve(gainsDb: Array(repeating: 0, count: 10)).masterGainDb == -11)
        #expect(try EqualizerCurve(gainsDb: [0, 0, 0, 0, 0, 0, 0, 0, 0, 6]).masterGainDb == -14)
        #expect(try EqualizerCurve(gainsDb: [0, 0, 0, 0, 0, 0, 0, 0, 0, 3.5]).masterGainDb == -11.5)
    }

    @Test func touchMapWritesEightBytes() throws {
        var map = TouchMap.allNone
        map = map.setting(.playPause, for: .single, on: .left)
        map = map.setting(.next, for: .hold, on: .right)
        #expect(map.payload == [1, 0, 0, 0, 0, 0, 0, 5])
        #expect(try EFFrame.encodedPayload(of: .setTouchMap(map)) == map.payload)
    }
}

extension EFFrame {
    static func encodedPayload(of command: EarbudCommand) throws -> [UInt8] {
        try command.frames().first?.payload ?? []
    }
}
