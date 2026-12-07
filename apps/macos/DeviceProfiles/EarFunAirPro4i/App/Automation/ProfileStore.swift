// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation

/// User-edited profiles. The starting set comes from ProfileCatalog until the user changes it.
@MainActor
final class ProfileStore {
    private static let key = "automation-profiles.v1"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var profiles: [AutomationProfile] {
        guard let data = defaults.data(forKey: Self.key),
            let stored = try? JSONDecoder().decode([AutomationProfile].self, from: data)
        else {
            return ProfileCatalog.defaults
        }
        return stored
    }

    /// Parses a comma or space separated list of bundle identifiers and saves it for one profile.
    func setBundleIdentifiers(_ text: String, for profileID: UUID) {
        let identifiers =
            text
            .split(whereSeparator: { $0 == "," || $0.isWhitespace })
            .map(String.init)
        var all = profiles
        guard let index = all.firstIndex(where: { $0.id == profileID }) else { return }
        all[index].bundleIdentifiers = identifiers
        if let data = try? JSONEncoder().encode(all) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
