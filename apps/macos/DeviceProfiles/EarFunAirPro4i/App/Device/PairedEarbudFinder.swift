// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import IOBluetooth

/// Finds the chosen earbuds among the Mac's paired Bluetooth devices. Devices are matched by address,
/// so renaming the earbuds does not break the link. This needs no Bluetooth scan permission.
enum PairedEarbudFinder {
    static func pairedDevices() -> [IOBluetoothDevice] {
        IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
    }

    static func chosenEarbud() -> IOBluetoothDevice? {
        pairedDevices().first { EarbudChoice.isChosen(address: $0.addressString) }
    }
}
