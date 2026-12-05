// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// Fits the TW230's 10 fixed bands to a parametric EQ curve.
///
/// The target is the profile's combined magnitude response at 200 log-spaced
/// points from 20 Hz to 20 kHz. Each hardware band is modelled as a peaking filter
/// with the device's Q. Cascaded filters add in dB, so the fit is a bounded least
/// squares problem, solved by coordinate descent over the device's gain range.
/// The preamp is not fitted: the device sets its own master gain.
public enum AutoEQSolver {
    public static let pointCount = 200
    public static let sampleRate = 48_000.0
    static let ridge = 0.01
    static let sweeps = 400

    public static func curve(for profile: PEQProfile) throws -> EqualizerCurve {
        try EqualizerCurve.snapped(fitBands(to: profile))
    }

    /// Unsnapped band gains in dB, clamped to the device range.
    public static func fitBands(to profile: PEQProfile) -> [Double] {
        let frequencies = logSpacedFrequencies()
        let target = frequencies.map { f in
            profile.filters.reduce(0) { $0 + $1.responseDb(atFrequency: f, sampleRate: sampleRate) }
        }
        let basis = bandBasis(frequencies: frequencies)
        return coordinateDescent(basis: basis, target: target, bounds: bounds)
    }

    static var bounds: ClosedRange<Double> {
        (EqualizerCurve.gainPositionsDb.first ?? -6)...(EqualizerCurve.gainPositionsDb.last ?? 6)
    }

    static func logSpacedFrequencies() -> [Double] {
        let low = log10(20.0)
        let high = log10(20_000.0)
        return (0..<pointCount).map { index in
            pow(10, low + (high - low) * Double(index) / Double(pointCount - 1))
        }
    }

    /// `basis[k][i]`: response in dB at point k of a unit-gain band i.
    static func bandBasis(frequencies: [Double]) -> [[Double]] {
        let bands = EqualizerCurve.bandsHz.map { centre in
            Biquad.peaking(frequency: centre, gainDb: 1, q: EqualizerCurve.q, sampleRate: sampleRate)
        }
        return frequencies.map { f in bands.map { $0.magnitudeDb(atFrequency: f, sampleRate: sampleRate) } }
    }

    static func coordinateDescent(basis: [[Double]], target: [Double], bounds: ClosedRange<Double>) -> [Double] {
        let bandCount = basis.first?.count ?? 0
        var gains = Array(repeating: 0.0, count: bandCount)
        let columnNorm = (0..<bandCount).map { i in basis.reduce(0) { $0 + $1[i] * $1[i] } + ridge }

        for _ in 0..<sweeps {
            var largestStep = 0.0
            for i in 0..<bandCount {
                var numerator = 0.0
                for k in basis.indices {
                    var residual = target[k]
                    for j in 0..<bandCount where j != i {
                        residual -= basis[k][j] * gains[j]
                    }
                    numerator += basis[k][i] * residual
                }
                let updated = min(max(numerator / columnNorm[i], bounds.lowerBound), bounds.upperBound)
                largestStep = max(largestStep, abs(updated - gains[i]))
                gains[i] = updated
            }
            if largestStep < 1e-7 { break }
        }
        return gains
    }
}
