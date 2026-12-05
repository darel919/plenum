// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Testing

@testable import PlenumCore

struct MicRoutePlanTests {
    @Test func aCallMovesTheInputToTheEarbuds() {
        let target = MicRoutePlan.target(current: "builtin", builtIn: "builtin", earbuds: "earbuds", callActive: true)
        #expect(target == "earbuds")
    }

    @Test func idleReturnsTheInputToTheBuiltInMicrophone() {
        let target = MicRoutePlan.target(current: "earbuds", builtIn: "builtin", earbuds: "earbuds", callActive: false)
        #expect(target == "builtin")
    }

    @Test func changesNothingWhenTheRouteIsAlreadySet() {
        let target = MicRoutePlan.target(current: "builtin", builtIn: "builtin", earbuds: "earbuds", callActive: false)
        #expect(target == nil)
    }

    @Test func keepsTheInputDuringACallWhenTheEarbudsAreMissing() {
        let target = MicRoutePlan.target(current: "builtin", builtIn: "builtin", earbuds: nil, callActive: true)
        #expect(target == nil)
    }
}
