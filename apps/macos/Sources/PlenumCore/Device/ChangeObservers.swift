// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Callbacks that run after a device's state changes. Each registration returns a token, so a
/// view can remove its callback when it is torn down and the list does not grow between opens.
@MainActor
public final class ChangeObservers {
    public struct Token: Hashable, Sendable {
        let id: UUID
    }

    private var callbacks: [Token: () -> Void] = [:]

    public init() {}

    public func add(_ callback: @escaping () -> Void) -> Token {
        let token = Token(id: UUID())
        callbacks[token] = callback
        return token
    }

    public func remove(_ token: Token) {
        callbacks[token] = nil
    }

    public func notify() {
        for callback in callbacks.values { callback() }
    }
}
