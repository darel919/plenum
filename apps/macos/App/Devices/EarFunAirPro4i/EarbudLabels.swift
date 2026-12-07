// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i

extension NoiseMode {
    var title: String {
        switch self {
        case .off: "Off"
        case .ambient: "Ambient"
        case .anc: "Noise Cancellation"
        }
    }
}

extension CancelMode {
    var title: String {
        switch self {
        case .standard: "Standard"
        case .balanced: "Balanced"
        case .wind: "Wind"
        case .adaptive: "Adaptive"
        }
    }
}

extension AmbientMode {
    var title: String {
        switch self {
        case .standard: "Standard"
        case .natural: "Natural"
        }
    }
}

extension VoicePromptVolume {
    var title: String { percent == 0 ? "Off" : "\(percent)%" }
}

extension VolumeLimit {
    var title: String { self == .off ? "Off" : "\(90 - 10 * (Int(rawValue) - 1)) dB" }
}

extension AutoOffTimer {
    var title: String { minutes.map { $0 == 120 ? "2 hours" : "\($0) min" } ?? "Never" }
}

extension TouchGesture {
    var title: String {
        switch self {
        case .single: "Single Tap"
        case .double: "Double Tap"
        case .triple: "Triple Tap"
        case .hold: "Touch and Hold"
        }
    }
}

extension Earbud {
    var title: String { self == .left ? "Left" : "Right" }
}

extension TouchAction {
    var menuTitle: String {
        switch self {
        case .none: "None"
        case .playPause: "Play / Pause"
        case .volumeUp: "Volume Up"
        case .volumeDown: "Volume Down"
        case .previous: "Previous Track"
        case .next: "Next Track"
        case .voiceAssistant: "Voice Assistant"
        case .gameMode: "Game Mode"
        case .noiseControl: "Noise Control"
        case .ancOff: "Noise Cancellation Off"
        case .powerOff: "Power Off"
        case .callRepeat: "Redial"
        case .spatialAudio: "Spatial Audio"
        case .ambientOff: "Ambient Off"
        case .ancAmbient: "Cancellation / Ambient"
        }
    }
}
