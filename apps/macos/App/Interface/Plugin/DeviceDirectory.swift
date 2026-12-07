// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import Observation
import PlenumCore
import PlenumPlatform

/// The devices the interface can show and which one is selected. A device that has a live session or is the Mac's
/// audio output wins until the user picks one, then the choice sticks across launches.
@MainActor
@Observable
final class DeviceDirectory {
    private static let preferredDevicePreference = "PlenumPreferredDeviceID"

    let presentations: [any DevicePresentation]

    private var preferredID: String?
    private var choseDevice = false

    init(presentations: [any DevicePresentation]) {
        self.presentations = presentations
        preferredID = UserDefaults.standard.string(forKey: Self.preferredDevicePreference)
    }

    func bind() {
        for presentation in presentations {
            presentation.bind()
        }
    }

    func unbind() {
        for presentation in presentations {
            presentation.unbind()
        }
    }

    var available: [any DevicePresentation] {
        presentations.filter(\.isAvailable)
    }

    var selected: (any DevicePresentation)? {
        let available = available
        let active = available.first { $0.isCurrentAudioOutput } ?? available.first { $0.hasActiveSession }
        let selectedID = DeviceChoice.resolve(
            preferred: preferredID, active: choseDevice ? nil : active?.deviceID, available: available.map(\.deviceID))
        return available.first { $0.deviceID == selectedID }
    }

    func select(deviceID: String) {
        preferredID = deviceID
        choseDevice = true
        UserDefaults.standard.set(deviceID, forKey: Self.preferredDevicePreference)
    }
}
