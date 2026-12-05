// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// A snapshot of the settings the client could read before an experiment.
/// The equalizer is not included: the earbuds do not answer reads for it.
public struct BaselineSnapshot: Codable, Equatable, Sendable {
    public let capturedAt: Date
    public let state: EarbudState

    public init(capturedAt: Date, state: EarbudState) {
        self.capturedAt = capturedAt
        self.state = state
    }
}

/// Turns a baseline back into the writes that restore it ("panic revert").
public enum RestorePlan {
    /// LDAC is switched off before two-device and game mode are restored, and
    /// back on last, so the restore never asks the earbuds for a conflicting pair.
    public static func commands(for baseline: EarbudState) -> [EarbudCommand] {
        var commands: [EarbudCommand] = []
        let ldacOn = baseline.ldac == true
        if let bits = baseline.qualityBits, baseline.ldac == false {
            commands.append(.setLDAC(false, base: bits))
        }
        commands += modeCommands(baseline)
        commands += settingCommands(baseline)
        if let bits = baseline.qualityBits, ldacOn {
            commands.append(.setLDAC(true, base: bits))
        }
        return commands
    }

    private static func modeCommands(_ state: EarbudState) -> [EarbudCommand] {
        var commands: [EarbudCommand] = []
        if let noise = state.noise { commands.append(.setNoise(noise)) }
        if let cancel = state.cancelMode { commands.append(.setCancelMode(cancel)) }
        if let ambient = state.ambient { commands.append(.setAmbient(ambient)) }
        if let game = state.gameMode { commands.append(.setGameMode(game)) }
        if let multipoint = state.multipoint { commands.append(.setMultipoint(multipoint)) }
        return commands
    }

    private static func settingCommands(_ state: EarbudState) -> [EarbudCommand] {
        var commands: [EarbudCommand] = []
        if let voice = state.voicePrompt { commands.append(.setVoicePrompt(voice)) }
        if let timer = state.autoOff { commands.append(.setAutoOff(timer)) }
        if let limit = state.volumeLimit { commands.append(.setVolumeLimit(limit)) }
        if let ringing = state.ringing { commands.append(.setFind(ringing)) }
        if let touchOff = state.touchOff { commands.append(.setTouchOff(touchOff)) }
        if let map = state.touchMap { commands.append(.setTouchMap(map)) }
        return commands
    }
}
