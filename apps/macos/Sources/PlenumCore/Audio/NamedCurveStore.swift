// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// A named set of band gains, such as a preset or a saved profile.
public struct NamedBandCurve: Codable, Equatable, Sendable {
    public let name: String
    public let gainsDb: [Double]

    public init(name: String, gainsDb: [Double]) {
        self.name = name
        self.gainsDb = gainsDb
    }
}

/// Keeps the user's named curves in user defaults. Saving a name that exists replaces that curve.
public struct NamedCurveStore {
    private let key: String
    private let defaults: UserDefaults

    public init(key: String, defaults: UserDefaults = .standard) {
        self.key = key
        self.defaults = defaults
    }

    public func load() -> [NamedBandCurve] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([NamedBandCurve].self, from: data)) ?? []
    }

    public func save(_ curve: NamedBandCurve) {
        let curves = load().filter { $0.name != curve.name } + [curve]
        guard let data = try? JSONEncoder().encode(curves) else { return }
        defaults.set(data, forKey: key)
    }
}
