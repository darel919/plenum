// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i
import PlenumCore

/// Draws the combined response of the ten bands on a log frequency axis, from -8 to +8 dB.
@MainActor
final class EQCurveView: NSView {
    var gainsDb: [Double] = Array(repeating: 0, count: EqualizerCurve.bandsHz.count) {
        didSet { needsDisplay = true }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.cornerCurve = .continuous
        layer?.backgroundColor = NSColor.quaternarySystemFill.cgColor
        heightAnchor.constraint(equalToConstant: 64).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func draw(_ dirtyRect: NSRect) {
        let zeroY = bounds.midY
        let scale = bounds.height / 16
        let zero = NSBezierPath()
        zero.move(to: CGPoint(x: 0, y: zeroY))
        zero.line(to: CGPoint(x: bounds.width, y: zeroY))
        NSColor.separatorColor.setStroke()
        zero.stroke()

        let path = NSBezierPath()
        for index in 0...120 {
            let fraction = Double(index) / 120
            let frequency = pow(10, log10(20) + fraction * (log10(20_000) - log10(20)))
            let db = max(-8, min(8, response(at: frequency)))
            let point = CGPoint(x: bounds.width * CGFloat(fraction), y: zeroY + CGFloat(db) * scale)
            index == 0 ? path.move(to: point) : path.line(to: point)
        }
        NSColor.controlAccentColor.setStroke()
        path.lineWidth = 2
        path.stroke()
    }

    private func response(at frequency: Double) -> Double {
        zip(EqualizerCurve.bandsHz, gainsDb).reduce(0) { total, band in
            let filter = Biquad.peaking(
                frequency: band.0, gainDb: band.1, q: EqualizerCurve.q, sampleRate: AutoEQSolver.sampleRate)
            return total + filter.magnitudeDb(atFrequency: frequency, sampleRate: AutoEQSolver.sampleRate)
        }
    }
}
