// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// The earbuds the user picked in Plenum, stored by Bluetooth address. Names are never compared: the
/// user can rename the earbuds, and macOS prefixes a name with its owner's.
enum EarbudChoice {
    private static let storageKey = "chosenEarbudAddress"

    /// The chosen earbuds' address key, or nil until the user picks them.
    static var addressKey: String? {
        UserDefaults.standard.string(forKey: storageKey)
    }

    /// Stores the device at this Bluetooth address as the earbuds. Text that is not an address is ignored.
    static func choose(address: String) {
        guard let key = BluetoothAddress.key(address) else { return }
        UserDefaults.standard.set(key, forKey: storageKey)
    }

    /// Whether an IOBluetooth address (as the device reports it) is the chosen earbuds.
    static func isChosen(address: String?) -> Bool {
        guard let address, let chosen = addressKey else { return false }
        return BluetoothAddress.key(address) == chosen
    }

    /// Whether a CoreAudio device UID belongs to the chosen earbuds. A Bluetooth audio UID starts with the address.
    static func isChosenAudioDevice(uid: String?) -> Bool {
        guard let uid, let chosen = addressKey else { return false }
        return BluetoothAddress.key(uid) == chosen
    }
}
