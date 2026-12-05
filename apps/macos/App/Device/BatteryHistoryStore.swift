// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation

/// Keeps the battery log across launches, in this user's defaults only.
struct BatteryHistoryStore {
    private static let key = "battery-log.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> BatteryLog {
        guard let data = defaults.data(forKey: Self.key),
            let log = try? JSONDecoder().decode(BatteryLog.self, from: data)
        else {
            return BatteryLog()
        }
        return log
    }

    func save(_ log: BatteryLog) {
        guard let data = try? JSONEncoder().encode(log) else { return }
        defaults.set(data, forKey: Self.key)
    }
}
