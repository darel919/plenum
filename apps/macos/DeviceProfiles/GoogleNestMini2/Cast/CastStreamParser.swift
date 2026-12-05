// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Cast V2 frames on the TLS socket: a 4-byte big-endian body length, then the protobuf body.
public enum CastFrame {
    /// Cast receivers reject larger messages, so a bigger declared length is treated as corruption
    /// rather than buffered.
    public static let maxBodyLength = 64 * 1024

    public static func encode(_ message: CastMessage) throws -> [UInt8] {
        let body = message.encodedBody()
        guard body.count <= maxBodyLength else { throw CastError.frameTooLarge(body.count) }
        let length = UInt32(body.count)
        let prefix: [UInt8] = [
            UInt8(length >> 24), UInt8(length >> 16 & 0xFF), UInt8(length >> 8 & 0xFF), UInt8(length & 0xFF),
        ]
        return prefix + body
    }
}

/// Splits a TLS byte stream into Cast messages. A partial frame waits for more bytes.
public struct CastStreamParser: Sendable {
    private var buffer: [UInt8] = []

    public init() {}

    public mutating func feed(_ bytes: [UInt8]) throws -> [CastMessage] {
        buffer.append(contentsOf: bytes)
        var messages: [CastMessage] = []
        while let body = try nextBody() {
            messages.append(try CastMessage.decodeBody(body))
        }
        return messages
    }

    private mutating func nextBody() throws -> [UInt8]? {
        guard buffer.count >= 4 else { return nil }
        let length = buffer.prefix(4).reduce(0) { $0 << 8 | Int($1) }
        guard length <= CastFrame.maxBodyLength else { throw CastError.frameTooLarge(length) }
        guard buffer.count >= 4 + length else { return nil }
        let body = Array(buffer[4..<4 + length])
        buffer.removeFirst(4 + length)
        return body
    }
}
