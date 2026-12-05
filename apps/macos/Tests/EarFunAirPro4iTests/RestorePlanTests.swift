// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i

struct RestorePlanTests {
    @Test func restoresEveryReadableSetting() throws {
        var baseline = EarbudState()
        baseline.noise = .ambient
        baseline.ambient = .natural
        baseline.voicePrompt = .quarter
        baseline.autoOff = .never
        baseline.qualityBits = 0
        let commands = RestorePlan.commands(for: baseline)
        #expect(commands.contains(.setNoise(.ambient)))
        #expect(commands.contains(.setAmbient(.natural)))
        #expect(commands.contains(.setVoicePrompt(.quarter)))
        #expect(commands.contains(.setAutoOff(.never)))
    }

    @Test func ldacIsTurnedOnLastAndOffFirst() throws {
        var on = EarbudState()
        on.qualityBits = 4
        on.gameMode = false
        let onCommands = RestorePlan.commands(for: on)
        #expect(onCommands.last == .setLDAC(true, base: 4))

        var off = EarbudState()
        off.qualityBits = 0
        off.multipoint = true
        let offCommands = RestorePlan.commands(for: off)
        #expect(offCommands.first == .setLDAC(false, base: 0))
    }

    @Test func emptyBaselineRestoresNothing() {
        #expect(RestorePlan.commands(for: EarbudState()).isEmpty)
    }
}
