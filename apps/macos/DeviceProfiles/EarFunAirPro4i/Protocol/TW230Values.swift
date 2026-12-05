// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

// Value encodings for the TW230. Raw values mirror the `values` tables in
// DeviceProfiles/EarFunAirPro4i/spec.json; EarFunAirPro4iTests fails if they drift apart.

public enum Earbud: Int, CaseIterable, Sendable, Codable {
    case left = 0
    case right = 1
}

public enum NoiseMode: UInt8, CaseIterable, Sendable, Codable {
    case off = 1
    case ambient = 2
    case anc = 3
}

public enum CancelMode: UInt8, CaseIterable, Sendable, Codable {
    case standard = 1
    case balanced = 2
    case wind = 3
    case adaptive = 4
}

public enum AmbientMode: UInt8, CaseIterable, Sendable, Codable {
    case standard = 1
    case natural = 2
}

public enum VoicePromptVolume: UInt8, CaseIterable, Sendable, Codable {
    case mute = 1
    case quarter = 2
    case half = 3
    case threeQuarters = 4
    case full = 5

    public var percent: Int {
        switch self {
        case .mute: 0
        case .quarter: 25
        case .half: 50
        case .threeQuarters: 75
        case .full: 100
        }
    }
}

public enum AutoOffTimer: UInt8, CaseIterable, Sendable, Codable {
    case minutes5 = 1
    case minutes10 = 2
    case minutes30 = 3
    case minutes60 = 4
    case minutes120 = 6
    case never = 255

    /// The sleep timer in minutes, or nil for "never".
    public var minutes: Int? {
        switch self {
        case .minutes5: 5
        case .minutes10: 10
        case .minutes30: 30
        case .minutes60: 60
        case .minutes120: 120
        case .never: nil
        }
    }
}

public enum VolumeLimit: UInt8, CaseIterable, Sendable, Codable {
    case off = 0
    case decibels90 = 1
    case decibels80 = 2
    case decibels70 = 3
    case decibels60 = 4
    case decibels50 = 5
}

public enum TouchGesture: Int, CaseIterable, Sendable {
    case single = 0
    case double = 1
    case triple = 2
    case hold = 3
}

/// Touch actions by their byte value. `label` matches the names in the spec file.
public enum TouchAction: UInt8, CaseIterable, Sendable, Codable {
    case none = 0
    case playPause = 1
    case volumeUp = 2
    case volumeDown = 3
    case previous = 4
    case next = 5
    case voiceAssistant = 6
    case gameMode = 7
    case noiseControl = 8
    case ancOff = 9
    case powerOff = 10
    case callRepeat = 11
    case spatialAudio = 12
    case ambientOff = 14
    case ancAmbient = 15

    public var label: String {
        switch self {
        case .none: "none"
        case .playPause: "play_pause"
        case .volumeUp: "volume_up"
        case .volumeDown: "volume_down"
        case .previous: "previous"
        case .next: "next"
        case .voiceAssistant: "voice_assistant"
        case .gameMode: "game_mode"
        case .noiseControl: "noise_control"
        case .ancOff: "anc_off"
        case .powerOff: "power_off"
        case .callRepeat: "call_repeat"
        case .spatialAudio: "spatial_audio"
        case .ambientOff: "ambient_off"
        case .ancAmbient: "anc_ambient"
        }
    }

    /// The actions EarFun's app offers on each gesture for this model.
    public static func offered(for gesture: TouchGesture) -> [TouchAction] {
        switch gesture {
        case .single, .double:
            [.volumeUp, .volumeDown, .previous, .next, .playPause, .voiceAssistant, .none]
        case .triple, .hold:
            [
                .volumeUp, .volumeDown, .previous, .next, .playPause, .voiceAssistant,
                .gameMode, .ancOff, .spatialAudio, .callRepeat, .none,
            ]
        }
    }
}

public enum AudioCodec: Sendable, Equatable, Codable {
    case aac, aptX, aptXHD, aptXAdaptive, aptXLossless, ldac, sbc

    public init(byte: UInt8) {
        switch byte {
        case 2: self = .aac
        case 3: self = .aptX
        case 4: self = .aptXHD
        case 5: self = .aptXAdaptive
        case 6: self = .aptXLossless
        case 7: self = .ldac
        default: self = .sbc
        }
    }

    public var label: String {
        switch self {
        case .aac: "AAC"
        case .aptX: "aptX"
        case .aptXHD: "aptX HD"
        case .aptXAdaptive: "aptX Adaptive"
        case .aptXLossless: "aptX Lossless"
        case .ldac: "LDAC"
        case .sbc: "SBC"
        }
    }
}
