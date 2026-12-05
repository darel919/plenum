// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

public struct BatterySample: Equatable, Sendable, Codable {
    public let time: Date
    public let left: Int?
    public let right: Int?
    public let caseLevel: Int?

    public init(time: Date, left: Int?, right: Int?, caseLevel: Int?) {
        self.time = time
        self.left = left
        self.right = right
        self.caseLevel = caseLevel
    }
}

/// Keeps recent battery readings and estimates how fast each cell drains.
public struct BatteryLog: Equatable, Sendable, Codable {
    public static let defaultCapacity = 500
    public static let minimumSpan: TimeInterval = 300

    public private(set) var samples: [BatterySample] = []
    public let capacity: Int

    public init(capacity: Int = BatteryLog.defaultCapacity) {
        self.capacity = capacity
    }

    /// Adds a reading. A reading identical to the previous one is not stored again.
    public mutating func record(_ sample: BatterySample) {
        if let last = samples.last, last.left == sample.left, last.right == sample.right,
            last.caseLevel == sample.caseLevel
        {
            return
        }
        samples.append(sample)
        if samples.count > capacity {
            samples.removeFirst(samples.count - capacity)
        }
    }

    /// Percent per hour the cell has lost over the trailing window (positive = draining,
    /// negative = charging). Nil until the readings span at least five minutes.
    public func dischargeRatePerHour(for cell: KeyPath<BatterySample, Int?>, window: TimeInterval = 7_200) -> Double? {
        guard let newest = samples.last?.time else { return nil }
        let points = samples.compactMap { sample -> (hours: Double, level: Double)? in
            guard let level = sample[keyPath: cell] else { return nil }
            let age = newest.timeIntervalSince(sample.time)
            guard age <= window else { return nil }
            return (-age / 3_600, Double(level))
        }
        guard let first = points.first, let last = points.last,
            first.hours < last.hours,
            last.hours - first.hours >= Self.minimumSpan / 3_600
        else {
            return nil
        }
        return -slope(points)
    }

    private func slope(_ points: [(hours: Double, level: Double)]) -> Double {
        let count = Double(points.count)
        let meanX = points.reduce(0) { $0 + $1.hours } / count
        let meanY = points.reduce(0) { $0 + $1.level } / count
        let covariance = points.reduce(0) { $0 + ($1.hours - meanX) * ($1.level - meanY) }
        let variance = points.reduce(0) { $0 + ($1.hours - meanX) * ($1.hours - meanX) }
        return variance == 0 ? 0 : covariance / variance
    }
}
