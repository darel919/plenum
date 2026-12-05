// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore
import Testing

@MainActor
struct ChangeObserversTests {
    @Test func everyRegisteredCallbackRunsOnNotify() {
        let observers = ChangeObservers()
        var calls = 0
        _ = observers.add { calls += 1 }
        _ = observers.add { calls += 1 }
        observers.notify()
        #expect(calls == 2)
    }

    @Test func aRemovedCallbackNoLongerRuns() {
        let observers = ChangeObservers()
        var calls = 0
        let token = observers.add { calls += 1 }
        observers.remove(token)
        observers.notify()
        #expect(calls == 0)
    }
}
