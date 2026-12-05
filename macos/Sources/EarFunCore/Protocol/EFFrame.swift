// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// One frame of EarFun's own protocol: `EF`, a two-byte command (high byte first),
/// the payload length, the payload, `(length + sum(payload)) & 0xFF`, then `FE`.
/// Both directions use the same layout. See protocol/earfun-tw230.json.
public struct EFFrame: Equatable, Sendable {
    public static let start: UInt8 = 0xEF
    public static let end: UInt8 = 0xFE
    public static let overhead = 6
    public static let maxPayload = 0xFF

    public let command: UInt16
    public let payload: [UInt8]

    public init(command: UInt16, payload: [UInt8] = []) throws {
        guard payload.count <= Self.maxPayload else {
            throw EFFrameError.payloadTooLong(payload.count)
        }
        self.command = command
        self.payload = payload
    }

    /// The command as four hex digits, the form used in protocol/earfun-tw230.json.
    public var code: String {
        String(command, radix: 16, uppercase: true).leftPadded(to: 4)
    }

    public func encoded() -> [UInt8] {
        [Self.start, UInt8(command >> 8), UInt8(command & 0xFF), UInt8(payload.count)]
            + payload
            + [Self.checksum(for: payload), Self.end]
    }

    public static func checksum(for payload: [UInt8]) -> UInt8 {
        UInt8(truncatingIfNeeded: payload.count + payload.reduce(0) { $0 + Int($1) })
    }
}

public enum EFFrameError: Error, Equatable {
    case payloadTooLong(Int)
}

extension String {
    public func leftPadded(to width: Int) -> String {
        count >= width ? self : String(repeating: "0", count: width - count) + self
    }
}
