// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AVFAudio
import Foundation

/// Live level of the default microphone in dBFS. Nothing is recorded or sent.
///
/// The caller must not start this while the earbuds are the input: capturing from them
/// switches Bluetooth into the call profile and degrades playback.
@MainActor
final class MicLevelMeter {
    private let engine = AVAudioEngine()
    private(set) var isRunning = false
    var onLevel: ((Float) -> Void)?

    func start() throws {
        guard !isRunning else { return }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable [weak self] buffer, _ in
            let level = Self.decibels(of: buffer)
            Task { @MainActor in self?.onLevel?(level) }
        }
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            throw error
        }
        isRunning = true
    }

    func stop() {
        guard isRunning else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
        onLevel?(-120)
    }

    nonisolated static func decibels(of buffer: AVAudioPCMBuffer) -> Float {
        guard let channel = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return -120 }
        var sum: Float = 0
        for index in 0..<Int(buffer.frameLength) {
            sum += channel[index] * channel[index]
        }
        let rms = (sum / Float(buffer.frameLength)).squareRoot()
        return max(20 * log10(max(rms, 1e-6)), -120)
    }
}
