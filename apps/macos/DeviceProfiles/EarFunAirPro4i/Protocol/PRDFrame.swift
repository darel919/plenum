// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The PRD §2.1 frame: `FF 04`, flags, payload length, vendor `00 0A`, group, opcode, payload.
/// There is no checksum. This codec is built from the PRD, not from device evidence. The device
/// path uses the `EF` frame in `EFFrame`, which is what the public evidence supports.
public struct PRDFrame: Equatable, Sendable {
    public static let magic: [UInt8] = [0xFF, 0x04]
    public static let vendor: [UInt8] = [0x00, 0x0A]
    public static let headerSize = 8
    public static let maxPayload = 0xFF

    public let flags: UInt8
    public let group: UInt8
    public let opcode: UInt8
    public let payload: [UInt8]

    public init(flags: UInt8 = 0x00, group: UInt8, opcode: UInt8, payload: [UInt8] = []) throws {
        guard flags == 0x00 || flags == 0x01 else { throw PRDFrameError.invalidFlags(flags) }
        guard payload.count <= Self.maxPayload else { throw PRDFrameError.payloadTooLong(payload.count) }
        self.flags = flags
        self.group = group
        self.opcode = opcode
        self.payload = payload
    }

    /// The 16-bit register code, such as `0x0309`.
    public var code: UInt16 { UInt16(group) << 8 | UInt16(opcode) }

    public func encoded() -> [UInt8] {
        Self.magic + [flags, UInt8(payload.count)] + Self.vendor + [group, opcode] + payload
    }
}

public enum PRDFrameError: Error, Equatable {
    case invalidFlags(UInt8)
    case payloadTooLong(Int)
}

/// Splits a byte stream into PRD frames. Without a checksum, a frame is accepted when its magic,
/// flags and vendor are valid; otherwise one byte is dropped and parsing resumes.
public struct PRDStreamParser: Sendable {
    private var buffer: [UInt8] = []

    public init() {}

    public mutating func feed(_ bytes: [UInt8]) -> [PRDFrame] {
        buffer.append(contentsOf: bytes)
        var frames: [PRDFrame] = []
        while let frame = nextFrame() {
            frames.append(frame)
        }
        return frames
    }

    /// Returns a frame, or nil when more bytes are needed. Drops bytes that cannot start a frame.
    private mutating func nextFrame() -> PRDFrame? {
        while buffer.count >= 2 {
            guard buffer[0] == PRDFrame.magic[0], buffer[1] == PRDFrame.magic[1] else {
                buffer.removeFirst()
                continue
            }
            guard buffer.count >= PRDFrame.headerSize else { return nil }
            let flags = buffer[2]
            let length = Int(buffer[3])
            guard buffer[4] == PRDFrame.vendor[0], buffer[5] == PRDFrame.vendor[1], flags <= 0x01 else {
                buffer.removeFirst()
                continue
            }
            let total = PRDFrame.headerSize + length
            guard buffer.count >= total else { return nil }
            let frame = try? PRDFrame(
                flags: flags, group: buffer[6], opcode: buffer[7],
                payload: Array(buffer[PRDFrame.headerSize..<total])
            )
            buffer.removeFirst(total)
            if let frame { return frame }
        }
        return nil
    }
}
