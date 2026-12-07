// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation
import GoogleNestMini2
import Observation
import PlenumCore

enum DeviceKind: String, Identifiable, CaseIterable {
    case earbuds
    case speaker

    var id: String { rawValue }

    var deviceID: String {
        switch self {
        case .earbuds: EarFunProfile.manifest.identity.deviceID
        case .speaker: NestProfile.manifest.identity.deviceID
        }
    }
}

/// The devices the interface can show and which one is selected. A device that has a live session or is the Mac's
/// audio output wins until the user picks one, then the choice sticks across launches.
@MainActor
@Observable
final class DeviceDirectory {
    private static let preferredDevicePreference = "PlenumPreferredDeviceID"

    let earbuds: EarbudModel
    let speaker: SpeakerModel

    private var preferredID: String?
    private var choseDevice = false

    init(earbuds: EarbudModel, speaker: SpeakerModel) {
        self.earbuds = earbuds
        self.speaker = speaker
        preferredID = UserDefaults.standard.string(forKey: Self.preferredDevicePreference)
    }

    func bind() {
        earbuds.bind()
        speaker.bind()
    }

    func unbind() {
        earbuds.unbind()
        speaker.unbind()
    }

    var available: [DeviceKind] {
        speaker.isAvailable ? [.earbuds, .speaker] : [.earbuds]
    }

    var selected: DeviceKind? {
        let available = available
        let active = activeDevice(in: available)
        let selectedID = DeviceChoice.resolve(
            preferred: preferredID, active: choseDevice ? nil : active?.deviceID, available: available.map(\.deviceID))
        return available.first { $0.deviceID == selectedID }
    }

    func select(_ kind: DeviceKind) {
        preferredID = kind.deviceID
        choseDevice = true
        UserDefaults.standard.set(kind.deviceID, forKey: Self.preferredDevicePreference)
    }

    private func activeDevice(in available: [DeviceKind]) -> DeviceKind? {
        available.first { isCurrentAudioOutput($0) } ?? available.first { hasActiveSession($0) }
    }

    private func isCurrentAudioOutput(_ kind: DeviceKind) -> Bool {
        switch kind {
        case .earbuds: earbuds.isCurrentAudioOutput
        case .speaker: speaker.isBluetoothOutput
        }
    }

    private func hasActiveSession(_ kind: DeviceKind) -> Bool {
        switch kind {
        case .earbuds: earbuds.hasActiveSession
        case .speaker: speaker.isConnected
        }
    }
}
