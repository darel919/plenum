// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumCore
import SwiftUI

/// The combined response of the ten bands, from 20 Hz to 20 kHz on a log axis, clipped to ±8 dB.
struct EqualizerCurveView: View {
    let gainsDb: [Double]

    var body: some View {
        Canvas { context, size in
            let zeroY = size.height / 2
            var zero = Path()
            zero.move(to: CGPoint(x: 0, y: zeroY))
            zero.addLine(to: CGPoint(x: size.width, y: zeroY))
            context.stroke(zero, with: .color(.secondary.opacity(0.4)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
            context.stroke(
                curve(in: size), with: .color(.accentColor), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
        }
        .frame(height: 96)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
    }

    private func curve(in size: CGSize) -> Path {
        let scale = size.height / 16
        var path = Path()
        for index in 0...120 {
            let fraction = Double(index) / 120
            let frequency = pow(10, log10(20) + fraction * (log10(20_000) - log10(20)))
            let db = max(-8, min(8, response(at: frequency)))
            let point = CGPoint(x: size.width * fraction, y: size.height / 2 - db * scale)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }

    private func response(at frequency: Double) -> Double {
        zip(EqualizerCurve.bandsHz, gainsDb).reduce(0) { total, band in
            let filter = Biquad.peaking(
                frequency: band.0, gainDb: band.1, q: EqualizerCurve.q, sampleRate: AutoEQSolver.sampleRate)
            return total + filter.magnitudeDb(atFrequency: frequency, sampleRate: AutoEQSolver.sampleRate)
        }
    }
}
