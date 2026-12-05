// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunCore

/// Recent frames in both directions, for the hex console. Capped so it cannot grow without bound.
@MainActor
final class Transcript {
    private(set) var lines: [String] = []
    private let capacity = 400

    func append(_ frame: EFFrame, direction: EarbudSession.Direction) {
        let tag = direction == .sent ? "TX" : "RX"
        let name = Opcode(rawValue: frame.command).map { String(describing: $0) } ?? "unknown"
        let payload = frame.payload.map { String($0, radix: 16).leftPadded(to: 2) }.joined(separator: " ")
        push("\(tag) \(frame.code) \(payload.isEmpty ? "-" : payload)  \(name)")
    }

    func note(_ text: String) {
        push("-- \(text)")
    }

    private func push(_ line: String) {
        lines.append(line)
        if lines.count > capacity {
            lines.removeFirst(lines.count - capacity)
        }
    }
}
