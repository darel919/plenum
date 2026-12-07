// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import PlenumCore
import PlenumPlatform

/// Moves the Mac's microphone to the earbuds while a call uses an input, and back to the built-in microphone
/// afterwards, so the earbuds stay on stereo playback when no call needs them. The hybrid desk mic overrides it.
///
/// It listens only while the earbuds are connected: a call can start at any time, and the earbuds are the only
/// device it switches to. The listeners are CoreAudio property events, so nothing polls.
@MainActor
final class SmartMicRouter {
    private static let enabledKey = "smartMicSwitching"

    private let voice: VoiceInputManager
    private let controller: EarbudDeviceController
    private let system = AudioObjectID(kAudioObjectSystemObject)
    private var systemListeners: [AudioPropertyListener] = []
    private var deviceListeners: [AudioPropertyListener] = []
    private var watchedDevices: [AudioDeviceID] = []
    private var suspended = false

    init(voice: VoiceInputManager, controller: EarbudDeviceController) {
        self.voice = voice
        self.controller = controller
        controller.addObserver { [weak self] in self?.sync() }
        sync()
    }

    /// On by default, as the PRD describes. The switch is a user choice in the device panel.
    var isEnabled: Bool {
        UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true
    }

    func setEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
        sync()
    }

    /// Plenum's own mic check captures the microphone, which would look like a call. Routing pauses while it runs.
    func setSuspended(_ value: Bool) {
        suspended = value
        reevaluate()
    }

    private func sync() {
        if controller.isConnected && isEnabled {
            start()
        } else {
            stop()
        }
    }

    private func start() {
        guard systemListeners.isEmpty else { return }
        let listeners = [
            AudioPropertyListener(object: system, selector: kAudioHardwarePropertyDefaultInputDevice) { [weak self] in
                self?.reevaluate()
            },
            AudioPropertyListener(object: system, selector: kAudioHardwarePropertyDevices) { [weak self] in
                self?.reevaluate()
            },
        ]
        systemListeners = listeners.compactMap { $0 }
        reevaluate()
    }

    private func stop() {
        systemListeners = []
        deviceListeners = []
        watchedDevices = []
    }

    private func reevaluate() {
        guard !suspended, !voice.isHybridEnabled, isEnabled, controller.isConnected else { return }
        refreshDeviceListeners()
        let callActive = watchedDevices.contains { AudioDevices.isRunningSomewhere($0) }
        let current = AudioDevices.defaultDevice(input: true).flatMap(AudioDevices.uid)
        guard
            let target = MicRoutePlan.target(
                current: current,
                builtIn: AudioDevices.builtInInput().flatMap(AudioDevices.uid),
                earbuds: earbudsInput().flatMap(AudioDevices.uid),
                callActive: callActive
            ),
            let device = AudioDevices.all().first(where: { AudioDevices.uid($0) == target })
        else {
            return
        }
        AudioDevices.setDefaultDevice(device, input: true)
    }

    /// A call shows up as an input that is running, so the built-in and earbud inputs are watched for it.
    /// The watch is rebuilt only when the set of devices changes.
    private func refreshDeviceListeners() {
        let devices = [AudioDevices.builtInInput(), earbudsInput()].compactMap { $0 }
        guard devices != watchedDevices else { return }
        watchedDevices = devices
        deviceListeners = devices.compactMap { device in
            AudioPropertyListener(object: device, selector: kAudioDevicePropertyDeviceIsRunningSomewhere) {
                [weak self] in self?.reevaluate()
            }
        }
    }

    private func earbudsInput() -> AudioDeviceID? {
        AudioDevices.all().first { device in
            AudioDevices.hasStreams(device, input: true)
                && EarbudChoice.isChosenAudioDevice(uid: AudioDevices.uid(device))
        }
    }
}
