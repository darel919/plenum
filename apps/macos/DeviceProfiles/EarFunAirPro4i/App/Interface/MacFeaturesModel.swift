// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Observation
import PlenumPlatform

/// The Mac-side switches in the Earbuds settings: spatial aggregate, app-aware profiles and the mic check.
/// The hybrid mic, smart call and LDAC switches live in the agent, so the views read those from `EarbudModel`.
@MainActor
@Observable
final class MacFeaturesModel {
    private(set) var spatialActive: Bool
    private(set) var automationEnabled: Bool
    private(set) var micLevelText = ""
    private(set) var isMicChecking = false
    var alertMessage: String?

    @ObservationIgnored private let controller: EarbudController
    @ObservationIgnored private let host: HostFeatures
    @ObservationIgnored private let meter = MicLevelMeter()

    init(controller: EarbudController, host: HostFeatures) {
        self.controller = controller
        self.host = host
        spatialActive = host.spatial.isActive
        automationEnabled = host.automation.isEnabled
        meter.onLevel = { [weak self] level in
            self?.micLevelText = level <= -120 ? "" : String(format: "%.0f dBFS", level)
        }
    }

    var profiles: [AutomationProfile] { host.profiles.profiles }

    var earbudsInputStatus: String? { host.voice.earbudsInputStatus() }

    func setSpatial(_ on: Bool) {
        let failure = host.spatial.setActive(on)
        spatialActive = host.spatial.isActive
        alertMessage = failure
    }

    func setAutomation(_ on: Bool) {
        host.automation.setEnabled(on)
        automationEnabled = host.automation.isEnabled
    }

    func setBundleIdentifiers(_ text: String, for profile: AutomationProfile) {
        host.profiles.setBundleIdentifiers(text, for: profile.id)
    }

    /// Only runs while the earbuds are not the input, so playback stays on AAC.
    func toggleMicCheck() {
        if meter.isRunning {
            stopMicCheck()
            return
        }
        if EarbudChoice.isChosenAudioDevice(uid: AudioDevices.defaultDevice(input: true).flatMap(AudioDevices.uid)) {
            alertMessage = "Turn on the hybrid desk mic first, so the earbuds stay on stereo playback."
            return
        }
        controller.setRoutingSuspended(true)
        do {
            try meter.start()
            isMicChecking = true
        } catch {
            controller.setRoutingSuspended(false)
            alertMessage = "The microphone is not available (\(error.localizedDescription))."
        }
    }

    func stopMicCheck() {
        guard meter.isRunning else { return }
        meter.stop()
        controller.setRoutingSuspended(false)
        isMicChecking = false
        micLevelText = ""
    }
}
