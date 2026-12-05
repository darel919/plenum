// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunCore
import IOBluetooth

/// Finds the earbuds among the Mac's paired Bluetooth devices by name, as external protocol reference does.
/// This needs no Bluetooth scan permission.
enum PairedEarbudFinder {
    static func pairedEarbud() -> IOBluetoothDevice? {
        let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        return devices.first { $0.name == TW230Model.bluetoothName }
    }
}
