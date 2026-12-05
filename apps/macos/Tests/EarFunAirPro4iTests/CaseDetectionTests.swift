// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation
import Testing

@Suite struct CaseDetectionTests {
    private let open: [UInt8] = [0, 0x40, 0x34, 0x44, 1, 0, 0x11, 0x55, 0x33, 100, 100, 75]
    private let hide: [UInt8] = [0, 0x40, 0x60, 0x70, 0, 0x1a, 0x11, 0x55, 0x34, 100, 100, 75]

    @Test func findsSupportedPairingModelOnlyWhenNearby() {
        var detector = CaseDetection()
        let id = UUID()
        let now = Date()
        #expect(
            detector.observe(
                serviceData: [0xa7, 0xb5, 0x4e], peripheralID: id, signal: -90,
                hasChosenEarbuds: false, now: now) == nil)
        #expect(
            detector.observe(
                serviceData: [0xa7, 0xb5, 0x4e], peripheralID: id, signal: -40,
                hasChosenEarbuds: false, now: now) == .supportedModel)
        #expect(
            detector.observe(
                serviceData: [1, 2, 3], peripheralID: UUID(), signal: -40,
                hasChosenEarbuds: false, now: now) == nil)
    }

    @Test func anonymousCaseRequiresChosenEarbudsAndLimitsRepeatedOffers() {
        var detector = CaseDetection()
        let id = UUID()
        let now = Date()
        #expect(
            detector.observe(
                serviceData: open, peripheralID: id, signal: -40,
                hasChosenEarbuds: false, now: now) == nil)
        #expect(
            detector.observe(
                serviceData: open, peripheralID: id, signal: -40,
                hasChosenEarbuds: true, now: now) == .unidentified)
        #expect(
            detector.observe(
                serviceData: open, peripheralID: id, signal: -40,
                hasChosenEarbuds: true, now: now.addingTimeInterval(5)) == nil)
        #expect(
            detector.observe(
                serviceData: hide, peripheralID: id, signal: -40,
                hasChosenEarbuds: true, now: now.addingTimeInterval(16)) == nil)
        #expect(
            detector.observe(
                serviceData: open, peripheralID: id, signal: -40,
                hasChosenEarbuds: true, now: now.addingTimeInterval(17)) == .unidentified)
    }
}
