// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Observation
import PlenumPlatform

/// Ten band positions on the device's 21 steps. Changes are sent after the slider settles, so a drag makes one
/// short burst of frames.
@MainActor
@Observable
final class EqualizerModel {
    static let centerStep = 10
    static let stepCount = EqualizerCurve.gainPositionsDb.count

    private(set) var steps: [Int]

    @ObservationIgnored private let onApply: (EqualizerCurve) -> Void
    @ObservationIgnored private var pendingApply: Task<Void, Never>?

    init(initial: EqualizerCurve?, onApply: @escaping (EqualizerCurve) -> Void) {
        self.onApply = onApply
        let flat = Array(repeating: 0.0, count: EqualizerCurve.bandsHz.count)
        steps = Self.steps(for: initial?.gainsDb ?? flat)
    }

    var gainsDb: [Double] { steps.map { EqualizerCurve.gainPositionsDb[$0] } }

    func setStep(_ step: Int, forBand band: Int) {
        let clamped = min(max(step, 0), Self.stepCount - 1)
        guard steps[band] != clamped else { return }
        if clamped == Self.centerStep { Motion.detent() }
        steps[band] = clamped
        scheduleApply()
    }

    func choose(_ gains: [Double]) {
        steps = Self.steps(for: gains)
        scheduleApply()
    }

    func flatten() {
        choose(Array(repeating: 0, count: steps.count))
    }

    private static func steps(for gains: [Double]) -> [Int] {
        gains.map { EqualizerCurve.gainPositionsDb.firstIndex(of: $0) ?? centerStep }
    }

    private func scheduleApply() {
        pendingApply?.cancel()
        pendingApply = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled, let self else { return }
            guard let curve = try? EqualizerCurve.snapped(gainsDb) else { return }
            onApply(curve)
        }
    }
}
