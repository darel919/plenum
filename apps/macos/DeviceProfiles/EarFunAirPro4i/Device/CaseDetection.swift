// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

public struct CaseDetection {
    public enum Candidate: Hashable, Sendable {
        case supportedModel
        case unidentified
    }

    private struct Seen: Hashable {
        let id: UUID
        let candidate: Candidate
    }

    private var seen: [Seen: Date] = [:]
    private var lastNotice: [Candidate: Date] = [:]

    public init() {}

    public mutating func observe(
        serviceData: [UInt8], peripheralID: UUID, signal: Int, hasChosenEarbuds: Bool, now: Date
    ) -> Candidate? {
        guard (-65 ... -1).contains(signal) else { return nil }
        let candidate: Candidate
        if serviceData == EarFunProfile.fastPairModelID {
            candidate = .supportedModel
        } else if let battery = FastPairBattery(serviceData: serviceData) {
            if battery.indication == .hide {
                seen.removeValue(forKey: Seen(id: peripheralID, candidate: .unidentified))
                return nil
            }
            guard hasChosenEarbuds else { return nil }
            candidate = .unidentified
        } else {
            return nil
        }
        let observation = Seen(id: peripheralID, candidate: candidate)
        if seen.count >= 64 { seen.removeAll() }
        let previous = seen.updateValue(now, forKey: observation)
        guard previous.map({ now.timeIntervalSince($0) >= 15 }) ?? true else { return nil }
        guard lastNotice[candidate].map({ now.timeIntervalSince($0) >= 15 }) ?? true else { return nil }
        lastNotice[candidate] = now
        return candidate
    }
}
