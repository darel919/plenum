// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// A user-level request. Each case maps to one or more frames; the safety policy
/// decides whether they may be sent (see SafetyPolicy).
public enum EarbudCommand: Equatable, Sendable, Codable {
    case read(Opcode)
    case setNoise(NoiseMode)
    case setCancelMode(CancelMode)
    case setAmbient(AmbientMode)
    case setGameMode(Bool)
    case setMultipoint(Bool)
    /// `base` is the last known quality byte; only the LDAC bit is changed.
    case setLDAC(Bool, base: UInt8)
    case setVoicePrompt(VoicePromptVolume)
    case setAutoOff(AutoOffTimer)
    case setVolumeLimit(VolumeLimit)
    case setFind(Set<Earbud>)
    case setTouchOff(Set<Earbud>)
    case setTouchMap(TouchMap)
    case powerOff
    case equalizer(EqualizerCurve)

    public var opcode: Opcode {
        switch self {
        case .read(let opcode): opcode
        case .setNoise: .noiseModeWrite
        case .setCancelMode: .noiseCancelModeWrite
        case .setAmbient: .ambientModeWrite
        case .setGameMode: .gameModeWrite
        case .setMultipoint: .multipointWrite
        case .setLDAC: .qualityWrite
        case .setVoicePrompt: .voicePromptVolumeWrite
        case .setAutoOff: .autoOffWrite
        case .setVolumeLimit: .volumeLimitWrite
        case .setFind: .findWrite
        case .setTouchOff: .touchOffWrite
        case .setTouchMap: .touchGesturesWrite
        case .powerOff: .powerOffWrite
        case .equalizer: .equalizerWrite
        }
    }

    public func frames() throws -> [EFFrame] {
        switch self {
        case .equalizer(let curve):
            return try curve.bandFrames()
        case .setLDAC(let on, let base):
            let bits = on ? base | EarbudState.ldacBit : base & ~EarbudState.ldacBit
            return [try frame([bits])]
        case .setTouchMap(let map):
            return [try frame(map.payload)]
        default:
            return [try frame(payload)]
        }
    }

    private var payload: [UInt8] {
        switch self {
        case .read: []
        case .setNoise(let mode): [mode.rawValue]
        case .setCancelMode(let mode): [mode.rawValue]
        case .setAmbient(let mode): [mode.rawValue]
        case .setGameMode(let on), .setMultipoint(let on): [Self.switchByte(on)]
        case .setVoicePrompt(let level): [level.rawValue]
        case .setAutoOff(let timer): [timer.rawValue]
        case .setVolumeLimit(let limit): [limit.rawValue]
        case .setFind(let ringing): Self.perEarbud(ringing, active: 1, idle: 0)
        case .setTouchOff(let off): Self.perEarbud(off, active: 1, idle: 2)
        case .powerOff: [1]
        case .setTouchMap, .equalizer, .setLDAC: []
        }
    }

    private func frame(_ payload: [UInt8]) throws -> EFFrame {
        try EFFrame(command: opcode.rawValue, payload: payload)
    }

    static func switchByte(_ on: Bool) -> UInt8 {
        on ? Switch.on : Switch.off
    }

    static func perEarbud(_ set: Set<Earbud>, active: UInt8, idle: UInt8) -> [UInt8] {
        Earbud.allCases.map { set.contains($0) ? active : idle }
    }
}

/// Switch bytes on the EarFun frame: 2 is on, 1 is off.
public enum Switch {
    public static let on: UInt8 = 2
    public static let off: UInt8 = 1
}
