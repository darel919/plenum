// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i

/// Recent frames in both directions, for the hex console. Capped so it cannot grow without bound.
@MainActor
final class Transcript {
    private(set) var lines: [String] = []
    /// Every line ever added. The agent sends only the lines a window has not seen, so it counts them.
    private(set) var appendedCount = 0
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

    /// Lines added after the first `count` lines, so the agent sends a window only what it has not seen.
    func lines(after count: Int) -> [String] {
        let oldest = appendedCount - lines.count
        return Array(lines.dropFirst(max(0, count - oldest)))
    }

    /// Adds lines the agent produced, so the window shows the same traffic as the agent.
    func appendRemote(_ newLines: [String]) {
        for line in newLines {
            push(line)
        }
    }

    private func push(_ line: String) {
        lines.append(line)
        appendedCount += 1
        if lines.count > capacity {
            lines.removeFirst(lines.count - capacity)
        }
    }
}
