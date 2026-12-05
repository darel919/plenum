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

    @objc private nonisolated func deviceConnected(
        _ _: IOBluetoothUserNotification, device: IOBluetoothDevice
    ) {
        let address = device.addressString
        let name = device.name
        let isPaired = device.isPaired()
        Task { @MainActor [weak self, address, name, isPaired] in
            self?.receivedConnect(address: address, name: name, isPaired: isPaired)
        }
    }

    @objc private nonisolated func deviceDisconnected(
        _ _: IOBluetoothUserNotification, device _: IOBluetoothDevice
    ) {
        Task { @MainActor [weak self] in
            self?.receivedDisconnect()
        }
    }

    private func receivedConnect(address: String?, name: String?, isPaired: Bool) {
        if waitingForPairing && isPaired,
            let name, name.hasSuffix(TW230Model.displayName), let address
        {
            EarbudChoice.choose(address: address)
            waitingForPairing = false
        }
        guard let address, EarbudChoice.isChosen(address: address),
            let device = PairedEarbudFinder.pairedDevices().first(where: { $0.addressString == address })
        else { return }
        watchDisconnect(of: device)
        onConnected()
    }

    private func receivedDisconnect() {
        disconnectNotification?.unregister()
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
