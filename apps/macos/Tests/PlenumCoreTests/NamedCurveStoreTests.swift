// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Foundation
import PlenumCore
import Testing

struct NamedCurveStoreTests {
    private func isolatedStore() throws -> NamedCurveStore {
        let suite = "NamedCurveStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return NamedCurveStore(key: "curves", defaults: defaults)
    }

    @Test func savedCurvesComeBackInTheOrderSaved() throws {
        let store = try isolatedStore()
        store.save(NamedBandCurve(name: "Desk", gainsDb: [1]))
        store.save(NamedBandCurve(name: "Sofa", gainsDb: [2]))
        #expect(
            store.load() == [NamedBandCurve(name: "Desk", gainsDb: [1]), NamedBandCurve(name: "Sofa", gainsDb: [2])])
    }

    @Test func savingAnExistingNameReplacesTheCurve() throws {
        let store = try isolatedStore()
        store.save(NamedBandCurve(name: "Desk", gainsDb: [1]))
        store.save(NamedBandCurve(name: "Desk", gainsDb: [-3]))
        #expect(store.load() == [NamedBandCurve(name: "Desk", gainsDb: [-3])])
    }
}
