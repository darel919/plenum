// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Splits a byte stream into newline-terminated messages. A socket read can end in the middle of a message,
/// so the framer keeps the unfinished tail until the next read completes it.
public struct LineFramer: Sendable {
    private var pending = Data()

    public init() {}

    /// Adds bytes from a read and returns each message that is now complete, without its newline.
    public mutating func append(_ bytes: Data) -> [Data] {
        pending.append(bytes)
        var lines: [Data] = []
        while let newline = pending.firstIndex(of: UInt8(ascii: "\n")) {
            lines.append(Data(pending[..<newline]))
            pending.removeSubrange(...newline)
        }
        return lines
    }

    /// Ends one message with the newline that `append` looks for. Messages must not contain raw newlines,
    /// which JSON encoding guarantees.
    public static func frame(_ message: Data) -> Data {
        message + Data([UInt8(ascii: "\n")])
    }
}
