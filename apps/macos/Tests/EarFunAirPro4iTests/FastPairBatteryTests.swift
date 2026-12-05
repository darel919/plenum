// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Testing

@Suite struct FastPairBatteryTests {
    @Test func readsObservedOpenAndHideAdvertisements() {
        let open = FastPairBattery(serviceData: [0, 0x40, 0x34, 0x44, 1, 0, 0x11, 0x55, 0x33, 100, 100, 75])
        let hide = FastPairBattery(serviceData: [0, 0x40, 0x60, 0x70, 0, 0x1a, 0x11, 0x55, 0x34, 100, 100, 75])
        #expect(open?.indication == .show)
        #expect(hide?.indication == .hide)
        #expect(open?.caseLevel == 75)
    }

    @Test func rejectsIncompleteAndInvalidPackets() {
        #expect(FastPairBattery(serviceData: [0, 0x40, 1, 2]) == nil)
        #expect(FastPairBattery(serviceData: [0, 0x33, 100, 100, 75]) == nil)
        #expect(FastPairBattery(serviceData: [0, 0x10, 1, 0x33, 101, 100, 75]) == nil)
    }

    @Test func handlesChargingAndUnknownLevels() {
        let battery = FastPairBattery(serviceData: [0, 0x10, 1, 0x33, 0xe4, 0xff, 42])
        #expect(battery?.left == 100)
        #expect(battery?.right == nil)
        #expect(battery?.caseLevel == 42)
    }
}
