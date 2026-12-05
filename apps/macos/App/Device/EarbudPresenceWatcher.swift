// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import IOBluetooth

/// Opens the earbud link when the chosen earbuds connect to the Mac, and closes it when they disconnect.
/// The system sends both notifications, so nothing polls while the earbuds are away.
@MainActor
final class EarbudPresenceWatcher: NSObject {
    private let onConnected: () -> Void
    private let onDisconnected: () -> Void
    private var connectNotification: IOBluetoothUserNotification?
    private var disconnectNotification: IOBluetoothUserNotification?
    private var waitingForPairing = false

    init(onConnected: @escaping () -> Void, onDisconnected: @escaping () -> Void) {
        self.onConnected = onConnected
        self.onDisconnected = onDisconnected
    }

    func start() {
        if let device = PairedEarbudFinder.chosenEarbud(), device.isConnected() {
            watchDisconnect(of: device)
            onConnected()
        }
        connectNotification = IOBluetoothDevice.register(
            forConnectNotifications: self, selector: #selector(deviceConnected(_:device:))
        )
    }

    func stop() {
        connectNotification?.unregister()
        connectNotification = nil
        disconnectNotification?.unregister()
        disconnectNotification = nil
    }

    func expectPairing() {
        waitingForPairing = true
    }

    @objc private func deviceConnected(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        if waitingForPairing && device.isPaired(),
            let name = device.name, name.hasSuffix(TW230Model.displayName), let address = device.addressString
        {
            EarbudChoice.choose(address: address)
            waitingForPairing = false
        }
        guard EarbudChoice.isChosen(address: device.addressString) else { return }
        watchDisconnect(of: device)
        onConnected()
    }

    @objc private func deviceDisconnected(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        notification.unregister()
        disconnectNotification = nil
        onDisconnected()
    }

    /// A disconnect notice is one-shot, so it is registered again on every connection.
    private func watchDisconnect(of device: IOBluetoothDevice) {
        disconnectNotification?.unregister()
        disconnectNotification = device.register(
            forDisconnectNotification: self, selector: #selector(deviceDisconnected(_:device:))
        )
    }
}
