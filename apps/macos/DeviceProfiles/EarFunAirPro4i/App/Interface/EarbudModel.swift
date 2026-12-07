// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Observation
import PlenumCore
import PlenumPlatform
import SwiftUI

/// What the SwiftUI views read from the earbud link. `EarbudController` is not observable, so each change it
/// announces bumps `revision`, and every computed property reads it to register a dependency with SwiftUI.
@MainActor
@Observable
final class EarbudModel: DevicePresentation {
    @ObservationIgnored let controller: EarbudController
    @ObservationIgnored let host: HostFeatures
    @ObservationIgnored let openConsole: () -> Void
    let equalizer: EqualizerModel
    let macFeatures: MacFeaturesModel
    @ObservationIgnored private var token: ChangeObservers.Token?
    private var revision = 0

    init(controller: EarbudController, host: HostFeatures, openConsole: @escaping () -> Void) {
        self.controller = controller
        self.host = host
        self.openConsole = openConsole
        equalizer = EqualizerModel(initial: controller.lastEqualizer) { controller.applyEqualizer($0) }
        macFeatures = MacFeaturesModel(controller: controller, host: host)
    }

    func bind() {
        guard token == nil else { return }
        token = controller.addObserver { [weak self] in self?.revision += 1 }
    }

    func unbind() {
        macFeatures.stopMicCheck()
        guard let token else { return }
        controller.removeObserver(token)
        self.token = nil
    }

    let deviceID = EarFunProfile.manifest.identity.deviceID
    let displayName = TW230Model.displayName
    let shortName = "Earbuds"
    let symbol = "earbuds"
    let isAvailable = true

    var subtitle: String {
        guard isConnected else { return isConnecting ? "Connecting…" : "Not Connected" }
        let levels = [state.batteryLeft, state.batteryRight].compactMap { $0 }
        return levels.min().map { "Battery \($0)%" } ?? "Connected"
    }

    func makeDetailView() -> AnyView { AnyView(EarbudDetailView(model: self)) }

    func makeQuickControlsView() -> AnyView { AnyView(EarbudQuickControls(model: self)) }

    var connection: ConnectionState { track(controller.connection) }
    var state: EarbudState { track(controller.state) }
    var notice: String? { track(controller.notice) }
    var isConnected: Bool { track(controller.isConnected) }
    var hasActiveSession: Bool { track(controller.isConnected || controller.connection == .connecting) }
    var isConnecting: Bool { track(controller.connection == .connecting) }
    var needsChoice: Bool { track(EarbudChoice.addressKey == nil) }

    var isCurrentAudioOutput: Bool {
        AudioDevices.defaultBluetoothOutputName().map(TW230Model.matchesBluetoothAudioOutput(name:)) ?? false
    }

    var hybridDeskMic: Bool { track(controller.hybridDeskMic) }
    var smartMicEnabled: Bool { track(controller.smartMicEnabled) }
    var ldacAutoEnabled: Bool { track(controller.ldacAutoEnabled) }
    var micNotice: String? { track(controller.micNotice) }

    func perform(_ commands: EarbudCommand...) {
        Task { await controller.run(commands) }
    }

    func connect() {
        Task { await controller.connect() }
    }

    func chooseEarbuds(address: String) {
        EarbudChoice.choose(address: address)
        revision += 1
        connect()
    }

    private func track<Value>(_ value: Value) -> Value {
        _ = revision
        return value
    }
}
