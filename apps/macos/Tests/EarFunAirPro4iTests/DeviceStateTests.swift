// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i

struct DeviceStateTests {
    private func reply(_ opcode: Opcode, _ payload: [UInt8]) throws -> EFFrame {
        try EFFrame(command: opcode.rawValue, payload: payload)
    }

    @Test func decodesBatteryAndCase() throws {
        var state = EarbudState()
        state.apply(try reply(.batteryRead, [80, 78]))
        state.apply(try reply(.caseBatteryRead, [92]))
        #expect(state.batteryLeft == 80)
        #expect(state.batteryRight == 78)
        #expect(state.caseBattery == 92)
    }

    @Test func rejectsImpossiblePercentages() throws {
        var state = EarbudState()
        state.apply(try reply(.batteryRead, [250, 40]))
        #expect(state.batteryLeft == nil)
        #expect(state.batteryRight == 40)
    }

    @Test func firmwareIsTextOrDottedNumbers() throws {
        var state = EarbudState()
        state.apply(try reply(.firmwareRead, Array("V1.0.3".utf8)))
        #expect(state.firmware == "V1.0.3")
        state.apply(try reply(.firmwareRead, [1, 0, 3]))
        #expect(state.firmware == "1.0.3")
    }

    @Test func decodesSwitchesAndModes() throws {
        var state = EarbudState()
        state.apply(try reply(.gameModeRead, [Switch.on]))
        state.apply(try reply(.multipointRead, [Switch.off]))
        state.apply(try reply(.noiseModeRead, [NoiseMode.anc.rawValue]))
        state.apply(try reply(.noiseCancelModeRead, [CancelMode.wind.rawValue]))
        state.apply(try reply(.audioModeRead, [7]))
        #expect(state.gameMode == true)
        #expect(state.multipoint == false)
        #expect(state.noise == .anc)
        #expect(state.cancelMode == .wind)
        #expect(state.codec == .ldac)
    }

    @Test func ldacIsBitFourOfQuality() throws {
        var state = EarbudState()
        state.apply(try reply(.qualityRead, [0b0001_0100]))
        #expect(state.ldac == true)
        state.apply(try reply(.qualityRead, [0]))
        #expect(state.ldac == false)
    }

    @Test func decodesEightByteTouchMap() throws {
        var state = EarbudState()
        state.apply(try reply(.touchGesturesRead, [1, 2, 3, 0, 5, 4, 6, 0]))
        let map = try #require(state.touchMap)
        #expect(map.action(.single, on: .left) == .playPause)
        #expect(map.action(.hold, on: .left) == .none)
        #expect(map.action(.single, on: .right) == .next)
    }

    @Test func decodesPerEarbudFlags() throws {
        var state = EarbudState()
        state.apply(try reply(.findRead, [1, 0]))
        state.apply(try reply(.touchOffRead, [1, 2]))
        #expect(state.ringing == [.left])
        #expect(state.touchOff == [.left])
    }

    @Test func shortPayloadsLeaveFieldsAlone() throws {
        var state = EarbudState()
        state.apply(try reply(.findRead, [1]))
        #expect(state.ringing == nil)
    }

    @Test func ignoresWriteEchoesAndUnknownFrames() throws {
        var state = EarbudState()
        #expect(state.apply(try reply(.noiseModeWrite, [3])) == false)
        #expect(state.apply(try EFFrame(command: 0x7777, payload: [1])) == false)
        #expect(state.noise == nil)
    }

    @Test func reportsWhetherAnythingChanged() throws {
        var state = EarbudState()
        #expect(state.apply(try reply(.caseBatteryRead, [50])) == true)
        #expect(state.apply(try reply(.caseBatteryRead, [50])) == false)
    }
}

struct PredictedStateTests {
    @Test func predictsTheValueAWriteWouldSet() {
        let state = EarbudState()
        #expect(state.predicted(after: .setNoise(.anc)).noise == .anc)
        #expect(state.predicted(after: .setLDAC(true, base: 0)).ldac == true)
        #expect(state.predicted(after: .setLDAC(false, base: 4)).ldac == false)
        #expect(state.predicted(after: .setTouchOff([.right])).touchOff == [.right])
    }

    @Test func leavesStateAloneForReadsAndPowerOff() {
        var state = EarbudState()
        state.noise = .off
        #expect(state.predicted(after: .read(.noiseModeRead)) == state)
        #expect(state.predicted(after: .powerOff) == state)
    }
}

struct AdvertisementTests {
    @Test func recognisesTheEarFunCompanyIdLittleEndian() {
        #expect(EarFunAdvertisement.isEarFun([0x70, 0x5A, 0x01]))
        #expect(!EarFunAdvertisement.isEarFun([0x5A, 0x70, 0x01]))
        #expect(EarFunAdvertisement.companyIdentifier(of: [0x70]) == nil)
    }
}
