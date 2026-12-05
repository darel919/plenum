// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

extension EarbudState {
    /// The state the earbuds should report once `command` lands. The UI shows this at
    /// once; the verification read later corrects it if the earbuds kept something else.
    public func predicted(after command: EarbudCommand) -> EarbudState {
        var next = self
        switch command {
        case .setNoise(let mode): next.noise = mode
        case .setCancelMode(let mode): next.cancelMode = mode
        case .setAmbient(let mode): next.ambient = mode
        case .setGameMode(let on): next.gameMode = on
        case .setMultipoint(let on): next.multipoint = on
        case .setLDAC(let on, let base): next.qualityBits = on ? base | Self.ldacBit : base & ~Self.ldacBit
        case .setVoicePrompt(let level): next.voicePrompt = level
        case .setAutoOff(let timer): next.autoOff = timer
        case .setVolumeLimit(let limit): next.volumeLimit = limit
        case .setFind(let ringing): next.ringing = ringing
        case .setTouchOff(let off): next.touchOff = off
        case .setTouchMap(let map): next.touchMap = map
        case .read, .powerOff, .equalizer: break
        }
        return next
    }
}
