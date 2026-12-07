// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// The audio duties the earbud link needs while the window is closed: smart call switching, the hybrid desk mic
/// and LDAC for USB-C dongles. They use CoreAudio only, so they run in the agent without AppKit.
@MainActor
final class AgentAudio {
    private let voice = VoiceInputManager()
    private let smartMic: SmartMicRouter
    private let ldacDongle = LDACDongleWatcher()
    private let spatial = SpatialAggregateManager()
    private let controller: EarbudDeviceController
    private var wasConnected = false
    /// Why the last hybrid desk mic change failed. Cleared by the next change that works.
    private(set) var micNotice: String?

    init(controller: EarbudDeviceController) {
        self.controller = controller
        smartMic = SmartMicRouter(voice: voice, controller: controller)
        ldacDongle.onHighRateDongle = { [weak self] in self?.enableLDAC() }
        controller.addObserver { [weak self] in self?.connectionChanged() }
        removeStaleSpatialDevice()
    }

    var smartMicEnabled: Bool { smartMic.isEnabled }
    var ldacAutoEnabled: Bool { ldacDongle.isEnabled }
    var hybridDeskMic: Bool { voice.isHybridEnabled }

    func setSmartMic(_ enabled: Bool) {
        smartMic.setEnabled(enabled)
    }

    func setLDACAuto(_ enabled: Bool) {
        ldacDongle.setEnabled(enabled)
        syncLDACWatch()
    }

    func setHybridDeskMic(_ enabled: Bool) {
        micNotice = voice.setHybridDeskMic(enabled)
    }

    /// Plenum's own mic check captures the microphone, which would look like a call. Routing pauses while it runs.
    func setRoutingSuspended(_ suspended: Bool) {
        smartMic.setSuspended(suspended)
    }

    /// The aggregate has no use without the earbuds, and CoreAudio keeps it until someone removes it, so it would
    /// sit in the Sound menu forever. The agent is the one process that sees every disconnect.
    private func connectionChanged() {
        let connected = controller.isConnected
        if wasConnected && !connected { _ = spatial.setActive(false) }
        wasConnected = connected
        syncLDACWatch()
    }

    /// A device left over from a crash or an older build has no earbuds behind it at agent start.
    private func removeStaleSpatialDevice() {
        if !controller.isConnected { _ = spatial.setActive(false) }
    }

    /// The USB-C watch runs only while the earbuds are connected, so an idle agent holds no CoreAudio listener.
    private func syncLDACWatch() {
        if controller.isConnected && ldacDongle.isEnabled {
            ldacDongle.start()
        } else {
            ldacDongle.stop()
        }
    }

    /// Asks for LDAC when a high-rate USB-C dongle is the output. The controller checks the state first.
    private func enableLDAC() {
        guard let bits = controller.state.qualityBits, controller.state.ldac == false else { return }
        controller.perform(.setLDAC(true, base: bits))
    }
}
