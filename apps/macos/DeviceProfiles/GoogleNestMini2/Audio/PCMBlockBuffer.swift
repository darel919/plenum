// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Converts floating-point samples to 24-bit integers and cuts them into fixed-size blocks for the
/// FLAC encoder. A partial frame waits for the next call, so channels never swap.
public struct PCMBlockBuffer: Sendable {
    public let channels: Int
    public let blockFrames: Int
    private var pending: [Int32] = []

    public init(channels: Int, blockFrames: Int) {
        self.channels = channels
        self.blockFrames = blockFrames
    }

    /// Appends interleaved samples in -1...1 and returns every block that is now complete.
    /// Each block holds `blockFrames * channels` interleaved values.
    public mutating func append(_ samples: [Float]) -> [[Int32]] {
        pending.append(contentsOf: samples.map(Self.int24))
        let blockLength = blockFrames * channels
        let wholeFrames = pending.count - pending.count % channels
        var blocks: [[Int32]] = []
        var start = 0
        while start + blockLength <= wholeFrames {
            blocks.append(Array(pending[start..<start + blockLength]))
            start += blockLength
        }
        pending.removeFirst(start)
        return blocks
    }

    /// Maps -1...1 to the signed 24-bit range. Out-of-range values clip; NaN becomes silence.
    public static func int24(_ sample: Float) -> Int32 {
        guard !sample.isNaN else { return 0 }
        let clamped = min(max(sample, -1), 1)
        return Int32((clamped * 8_388_607).rounded())
    }
}
