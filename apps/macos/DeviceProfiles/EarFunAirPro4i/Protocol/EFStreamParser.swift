// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Splits the RFCOMM byte stream into frames. Reads may arrive in any size, so
/// bytes are kept until a whole frame is present. A frame whose end byte or
/// checksum is wrong means the stream is out of step: the parser drops one byte
/// and looks for the next `EF`.
public struct EFStreamParser: Sendable {
    private enum Step {
        case needMore
        case dropped
        case frame(EFFrame)
    }

    private var buffer: [UInt8] = []

    public init() {}

    public var pendingByteCount: Int { buffer.count }

    public mutating func feed(_ bytes: [UInt8]) -> [EFFrame] {
        buffer.append(contentsOf: bytes)
        var frames: [EFFrame] = []
        loop: while true {
            switch step() {
            case .needMore: break loop
            case .dropped: continue loop
            case .frame(let frame): frames.append(frame)
            }
        }
        return frames
    }

    private mutating func step() -> Step {
        guard let start = buffer.firstIndex(of: EFFrame.start) else {
            buffer.removeAll()
            return .needMore
        }
        if start > 0 { buffer.removeFirst(start) }
        guard buffer.count >= EFFrame.overhead else { return .needMore }

        let payloadLength = Int(buffer[3])
        let total = payloadLength + EFFrame.overhead
        guard buffer.count >= total else { return .needMore }

        let payload = Array(buffer[4..<(4 + payloadLength)])
        guard buffer[total - 1] == EFFrame.end,
            buffer[total - 2] == EFFrame.checksum(for: payload),
            let frame = try? EFFrame(command: UInt16(buffer[1]) << 8 | UInt16(buffer[2]), payload: payload)
        else {
            buffer.removeFirst()
            return .dropped
        }
        buffer.removeFirst(total)
        return .frame(frame)
    }
}
