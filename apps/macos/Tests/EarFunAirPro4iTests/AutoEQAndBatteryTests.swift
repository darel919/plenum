// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import Testing

@testable import EarFunAirPro4i
@testable import PlenumCore

struct AutoEQSolverTests {
    @Test func recoversASingleBandBoost() throws {
        let profile = PEQProfile(filters: [PEQFilter(kind: .peak, frequency: 1000, gainDb: 4, q: 0.7)])
        let gains = AutoEQSolver.fitBands(to: profile)
        let index = try #require(EqualizerCurve.bandsHz.firstIndex(of: 1000))
        #expect(abs(gains[index] - 4) < 0.6)
        #expect(abs(gains[0]) < 0.6)
    }

    @Test func fitsStayInsideTheDeviceRange() {
        let profile = PEQProfile(filters: [PEQFilter(kind: .lowShelf, frequency: 100, gainDb: 20, q: 0.7)])
        let gains = AutoEQSolver.fitBands(to: profile)
        #expect(gains.allSatisfy { $0 >= -6 && $0 <= 6 })
    }

    @Test func curveIsSnappedToSliderSteps() throws {
        let profile = PEQProfile(filters: [PEQFilter(kind: .peak, frequency: 4000, gainDb: -3, q: 1)])
        let curve = try AutoEQSolver.curve(for: profile)
        #expect(curve.gainsDb.allSatisfy { EqualizerCurve.gainPositionsDb.contains($0) })
        let index = try #require(EqualizerCurve.bandsHz.firstIndex(of: 4000))
        #expect(curve.gainsDb[index] <= -2.5)
    }
}

struct BatteryLogTests {
    private func sample(minutesAgo: Double, left: Int?) -> BatterySample {
        let base = Date(timeIntervalSince1970: 1_000_000)
        return BatterySample(time: base.addingTimeInterval(-minutesAgo * 60), left: left, right: 80, caseLevel: nil)
    }

    @Test func estimatesDischargeRatePerHour() {
        var log = BatteryLog()
        log.record(sample(minutesAgo: 60, left: 90))
        log.record(sample(minutesAgo: 30, left: 85))
        log.record(sample(minutesAgo: 0, left: 80))
        let rate = log.dischargeRatePerHour(for: \.left)
        #expect(rate != nil)
        #expect(abs((rate ?? 0) - 10) < 0.5)
    }

    @Test func needsFiveMinutesOfSpan() {
        var log = BatteryLog()
        log.record(sample(minutesAgo: 2, left: 90))
        log.record(sample(minutesAgo: 0, left: 89))
        #expect(log.dischargeRatePerHour(for: \.left) == nil)
    }

    @Test func skipsDuplicatesAndCapsHistory() {
        var log = BatteryLog(capacity: 3)
        for minute in 0..<5 {
            log.record(sample(minutesAgo: Double(10 - minute), left: 80 - minute))
        }
        log.record(sample(minutesAgo: 0, left: 75))
        #expect(log.samples.count == 3)
    }
}
