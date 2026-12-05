// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreBluetooth
import EarFunAirPro4i

@MainActor
final class CaseDiscovery: NSObject, @preconcurrency CBCentralManagerDelegate {
    var onCandidate: ((CaseDetection.Candidate) -> Void)?
    var hasChosenEarbuds: () -> Bool = { false }
    private var central: CBCentralManager?
    private var detection = CaseDetection()

    func start() {
        guard central == nil else { return }
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func stop() {
        central?.stopScan()
        central = nil
        detection = CaseDetection()
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central === self.central, central.state == .poweredOn else { return }
        central.scanForPeripherals(
            withServices: [CBUUID(string: "FE2C")],
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func centralManager(
        _ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any], rssi: NSNumber
    ) {
        guard central === self.central,
            let serviceData = advertisementData[CBAdvertisementDataServiceDataKey] as? [CBUUID: Data],
            let data = serviceData[CBUUID(string: "FE2C")]
        else { return }
        if let candidate = detection.observe(
            serviceData: [UInt8](data), peripheralID: peripheral.identifier, signal: rssi.intValue,
            hasChosenEarbuds: hasChosenEarbuds(), now: Date()
        ) {
            onCandidate?(candidate)
        }
    }
}
