// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The eight touch bindings in one frame: the left earbud's single, double,
/// triple and hold actions, then the right earbud's in the same order.
public struct TouchMap: Equatable, Sendable, Codable {
    public static let byteCount = 8
    public private(set) var actions: [TouchAction]

    public static let allNone = TouchMap(actions: Array(repeating: .none, count: byteCount))

    private init(actions: [TouchAction]) {
        self.actions = actions
    }

    public init(payload: [UInt8]) throws {
        guard payload.count == Self.byteCount else { throw TouchMapError.wrongLength(payload.count) }
        let decoded = payload.compactMap { TouchAction(rawValue: $0) }
        guard decoded.count == Self.byteCount else { throw TouchMapError.unknownAction }
        self.actions = decoded
    }

    public func action(_ gesture: TouchGesture, on earbud: Earbud) -> TouchAction {
        actions[Self.index(gesture, earbud)]
    }

    public func setting(_ action: TouchAction, for gesture: TouchGesture, on earbud: Earbud) -> TouchMap {
        var copy = self
        copy.actions[Self.index(gesture, earbud)] = action
        return copy
    }

    public var payload: [UInt8] {
        actions.map(\.rawValue)
    }

    public func bindingCount(of action: TouchAction) -> Int {
        actions.filter { $0 == action }.count
    }

    private static func index(_ gesture: TouchGesture, _ earbud: Earbud) -> Int {
        earbud.rawValue * 4 + gesture.rawValue
    }
}

public enum TouchMapError: Error, Equatable {
    case wrongLength(Int)
    case unknownAction
}
