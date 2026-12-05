// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2

/// Turns captured samples into FLAC frames. The encoder keeps state between frames, so `push` must
/// be called from one thread only: the CoreAudio IO thread that `SystemAudioCapture` uses.
final class FLACEncodingPump: @unchecked Sendable {
    static let blockFrames = 4096

    let header: [UInt8]
    private var encoder: FLACEncoder
    private var blocks: PCMBlockBuffer

    init(sampleRate: Int, channels: Int) throws {
        encoder = try FLACEncoder(
            sampleRate: sampleRate, channels: channels, bitsPerSample: 24, blockSize: Self.blockFrames)
        blocks = PCMBlockBuffer(channels: channels, blockFrames: Self.blockFrames)
        header = encoder.streamHeader()
    }

    /// Encodes every block the samples complete and passes each frame to `emit`.
    func push(_ samples: [Float], emit: ([UInt8]) -> Void) {
        for block in blocks.append(samples) {
            guard let frame = try? encoder.encodeFrame(block) else { continue }
            emit(frame)
        }
    }
}
