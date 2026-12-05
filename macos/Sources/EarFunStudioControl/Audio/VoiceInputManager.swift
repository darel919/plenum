// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import EarFunCore

/// Hybrid desk mic: the earbuds stay on AAC playback while the Mac's built-in microphone
/// takes over input. Also reports the wideband or narrowband state of the earbuds' input.
///
/// Forcing mSBC from the Mac is not possible through public APIs, so this manager only
/// observes the negotiated rate: 16 kHz is wideband, 8 kHz is telephone quality.
@MainActor
final class VoiceInputManager {
    private(set) var isHybridEnabled = false
    private var previousInput: AudioDeviceID?

    /// Returns an error message when the switch could not be made.
    func setHybridDeskMic(_ enabled: Bool) -> String? {
        guard enabled != isHybridEnabled else { return nil }
        if enabled {
            guard let builtIn = Self.builtInInput() else { return "No built-in microphone was found." }
            previousInput = AudioDevices.defaultDevice(input: true)
            guard AudioDevices.setDefaultDevice(builtIn, input: true) else { return "macOS would not switch the input device." }
        } else if let previousInput {
            AudioDevices.setDefaultDevice(previousInput, input: true)
            self.previousInput = nil
        }
        isHybridEnabled = enabled
        return nil
    }

    /// One line describing the earbuds' microphone, or nil when the earbuds are not the input.
    func earbudsInputStatus() -> String? {
        guard let input = AudioDevices.defaultDevice(input: true),
              AudioDevices.name(input) == TW230Model.bluetoothName,
              let rate = AudioDevices.sampleRate(input)
        else {
            return nil
        }
        return rate >= 16_000
            ? "Earbuds microphone: wideband (\(Int(rate / 1000)) kHz)"
            : "Earbuds microphone: narrowband (\(Int(rate / 1000)) kHz), telephone quality"
    }

    private static func builtInInput() -> AudioDeviceID? {
        AudioDevices.all().first { device in
            AudioDevices.hasStreams(device, input: true)
                && AudioDevices.transportType(device) == kAudioDeviceTransportTypeBuiltIn
        }
    }
}
