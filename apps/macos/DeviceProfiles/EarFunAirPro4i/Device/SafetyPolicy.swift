// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Rules that sit between a user request and the radio.
///
/// Anti-brick: the only frames this app can build carry an `Opcode`, and that enum is
/// the allowlist. Factory reset, renaming, pairing and device-list reads have no case
/// there, so they cannot be sent even by a bug in a caller.
public enum SafetyPolicy {
    /// Turns a request into the ordered commands to send, given the last known state.
    /// LDAC is the flipper: turning it on first turns off the features it cannot run with.
    /// Turning those features on while LDAC is active is refused instead.
    public static func plan(_ command: EarbudCommand, given state: EarbudState) throws -> [EarbudCommand] {
        switch command {
        case .setLDAC(true, _):
            var steps: [EarbudCommand] = []
            if state.multipoint == true { steps.append(.setMultipoint(false)) }
            if state.gameMode == true { steps.append(.setGameMode(false)) }
            return steps + [command]
        case .setMultipoint(true), .setGameMode(true):
            if state.ldac == true { throw SafetyError.ldacIsActive }
            return [command]
        case .setTouchMap(let map):
            guard map.bindingCount(of: .playPause) > 0 else { throw SafetyError.playPauseWouldBeRemoved }
            return [command]
        default:
            return [command]
        }
    }

    /// Commands the user must confirm on screen before they are sent.
    public static func requiresConfirmation(_ command: EarbudCommand) -> Bool {
        if case .powerOff = command { return true }
        return false
    }
}

public enum SafetyError: Error, Equatable {
    case ldacIsActive
    case playPauseWouldBeRemoved
}
