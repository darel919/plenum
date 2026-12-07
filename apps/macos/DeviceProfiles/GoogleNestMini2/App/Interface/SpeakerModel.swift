// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2
import Observation
import PlenumCore
import PlenumPlatform
import SwiftUI

/// What the speaker views read from `NestController`. It bumps `revision` on each change, like `EarbudModel`.
@MainActor
@Observable
final class SpeakerModel: DevicePresentation {
    @ObservationIgnored let nest: NestController
    @ObservationIgnored private var token: ChangeObservers.Token?
    private var revision = 0

    init(nest: NestController) {
        self.nest = nest
    }

    let deviceID = NestProfile.manifest.identity.deviceID
    let displayName = NestProfile.manifest.identity.displayName
    let shortName = "Speaker"
    let symbol = "homepodmini"

    var subtitle: String { connectedReceiverName ?? "Not Connected" }
    var isCurrentAudioOutput: Bool { isBluetoothOutput }
    var hasActiveSession: Bool { isConnected }

    func makeDetailView() -> AnyView { AnyView(SpeakerDetailView(model: self)) }

    func makeQuickControlsView() -> AnyView { AnyView(SpeakerQuickControls(model: self)) }

    func bind() {
        guard token == nil else { return }
        token = nest.addObserver { [weak self] in self?.revision += 1 }
    }

    func unbind() {
        guard let token else { return }
        nest.removeObserver(token)
        self.token = nil
    }

    var receivers: [CastDiscovery.Receiver] { track(nest.receivers) }
    var connectedReceiver: CastDiscovery.Receiver? { track(nest.connectedReceiver) }
    var isConnected: Bool { track(nest.isConnected) }
    var isBluetoothOutput: Bool { track(nest.isBluetoothOutput) }
    var isAvailable: Bool { track(nest.isAvailable) }
    var volumeLevel: Double { track(nest.volume?.level ?? 0) }
    var isMuted: Bool { track(nest.volume?.muted == true) }
    var macAudio: MacAudioPlayback { track(nest.macAudio) }

    var isPlayingMacAudio: Bool { macAudio == .playing || macAudio == .starting }

    var statusText: String {
        track(())
        if nest.isBluetoothOutput && nest.receivers.isEmpty {
            return "Selected as the Mac’s Bluetooth audio output."
        }
        switch nest.macAudio {
        case .starting: return "Starting Mac audio…"
        case .playing: return "Playing Mac audio on \(nest.connectedReceiver?.identity.friendlyName ?? "speaker")."
        case .failed(let message): return message
        case .off: break
        }
        if nest.receivers.isEmpty { return "No Google Cast speaker found on this network." }
        switch nest.connection {
        case .disconnected: return "Choose a speaker to control it."
        case .connecting: return "Connecting…"
        case .connected(let name): return "Connected to \(name)."
        case .failed(let message): return message
        }
    }

    var receiverNames: [String] { receivers.map(\.identity.friendlyName) }

    var connectedReceiverName: String? { connectedReceiver?.identity.friendlyName }

    func selectReceiver(named name: String?) {
        guard let receiver = nest.receivers.first(where: { $0.identity.friendlyName == name }) else { return }
        Task { await nest.connect(to: receiver) }
    }

    func setVolume(_ level: Double) {
        nest.setVolume(level)
    }

    func setMuted(_ muted: Bool) {
        nest.setMuted(muted)
    }

    func setMacAudio(_ on: Bool) {
        Task { await nest.setMacAudioPlayback(on) }
    }

    private func track<Value>(_ value: Value) -> Value {
        _ = revision
        return value
    }
}
