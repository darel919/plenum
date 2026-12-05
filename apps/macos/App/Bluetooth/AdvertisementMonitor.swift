// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreBluetooth
import EarFunAirPro4i

/// Listens for EarFun's BLE advertisements and reports each new payload as hex.
/// Used from the hex console only: the payload layout is not yet known, so nothing is decoded.
@MainActor
final class AdvertisementMonitor: NSObject, @preconcurrency CBCentralManagerDelegate {
    var onAdvertisement: ((String, [UInt8]) -> Void)?
    private var central: CBCentralManager?
    private var lastPayload: [UInt8] = []

    var isListening: Bool { central != nil }

    func start() {
        guard central == nil else { return }
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func stop() {
        central?.stopScan()
        central = nil
        lastPayload = []
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === self.central else { return }
        guard central.state == .poweredOn else { return }
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi _: NSNumber
    ) {
        guard central === self.central else { return }
        if let data = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data {
            let payload = [UInt8](data)
            if EarFunAdvertisement.isEarFun(payload), payload != lastPayload {
                lastPayload = payload
                onAdvertisement?(peripheral.name ?? "unnamed", payload)
            }
        }
    }
}
