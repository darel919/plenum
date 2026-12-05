// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import EarFunCore
import Foundation

/// Watches the default output. When a USB-C transmitter is selected at 88.2 kHz or above,
/// it asks for LDAC. The controller plans the switch, so two devices and game mode are turned off first.
@MainActor
final class LDACDongleWatcher {
    static let highRateThreshold = 88_200.0
    static let enabledKey = "ldac-dongle-auto-switch"

    var onHighRateDongle: (() -> Void)?
    private(set) var isEnabled: Bool
    private var lastTriggered: AudioDeviceID?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isEnabled = defaults.object(forKey: Self.enabledKey) as? Bool ?? true
    }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        defaults.set(enabled, forKey: Self.enabledKey)
        if !enabled { lastTriggered = nil }
    }

    func start() {
        AudioDevices.listen(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice) {
            Task { @MainActor in self.evaluate() }
        }
        evaluate()
    }

    func evaluate() {
        guard isEnabled, let output = AudioDevices.defaultDevice(input: false) else { return }
        let isUSB = AudioDevices.transportType(output) == kAudioDeviceTransportTypeUSB
        let rate = AudioDevices.sampleRate(output) ?? 0
        guard isUSB, rate >= Self.highRateThreshold else {
            lastTriggered = nil
            return
        }
        guard lastTriggered != output else { return }
        lastTriggered = output
        onHighRateDongle?()
    }
}
