// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i

struct SafetyPolicyTests {
    private func state(multipoint: Bool? = nil, game: Bool? = nil, quality: UInt8? = nil) -> EarbudState {
        var state = EarbudState()
        state.multipoint = multipoint
        state.gameMode = game
        state.qualityBits = quality
        return state
    }

    @Test func enablingLDACTurnsOffConflictingModesFirst() throws {
        let plan = try SafetyPolicy.plan(
            .setLDAC(true, base: 0), given: state(multipoint: true, game: true, quality: 0))
        #expect(plan == [.setMultipoint(false), .setGameMode(false), .setLDAC(true, base: 0)])
    }

    @Test func enablingLDACWithNoConflictsSendsOnlyLDAC() throws {
        let plan = try SafetyPolicy.plan(.setLDAC(true, base: 0), given: state(multipoint: false, game: false))
        #expect(plan == [.setLDAC(true, base: 0)])
    }

    @Test func multipointAndGameAreRefusedWhileLDACIsOn() {
        let active = state(quality: 4)
        #expect(throws: SafetyError.ldacIsActive) { try SafetyPolicy.plan(.setMultipoint(true), given: active) }
        #expect(throws: SafetyError.ldacIsActive) { try SafetyPolicy.plan(.setGameMode(true), given: active) }
        #expect((try? SafetyPolicy.plan(.setGameMode(false), given: active)) == [.setGameMode(false)])
    }

    @Test func touchMapMayNotRemoveEveryPlayPause() {
        let map = TouchMap.allNone
        #expect(throws: SafetyError.playPauseWouldBeRemoved) {
            try SafetyPolicy.plan(.setTouchMap(map), given: EarbudState())
        }
        let withPlay = map.setting(.playPause, for: .double, on: .right)
        #expect((try? SafetyPolicy.plan(.setTouchMap(withPlay), given: EarbudState())) != nil)
    }

    @Test func onlyPowerOffNeedsConfirmation() {
        #expect(SafetyPolicy.requiresConfirmation(.powerOff))
        #expect(!SafetyPolicy.requiresConfirmation(.setNoise(.off)))
    }

    @Test func everyCommandUsesAnAllowlistedOpcode() throws {
        let allowed = Set(Opcode.allCases.map(\.rawValue))
        let commands: [EarbudCommand] = [
            .setNoise(.anc), .setVoicePrompt(.half), .powerOff, .setFind([.left]), .setTouchOff([]),
            .read(.batteryRead),
        ]
        for command in commands {
            #expect(allowed.contains(command.opcode.rawValue))
        }
    }
}
