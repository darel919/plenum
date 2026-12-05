// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Second-order IIR section using the RBJ Audio EQ Cookbook forms.
/// Coefficients are normalised so that a0 = 1.
public struct Biquad: Equatable, Sendable {
    public let b0: Double
    public let b1: Double
    public let b2: Double
    public let a1: Double
    public let a2: Double

    private init(_ b0: Double, _ b1: Double, _ b2: Double, _ a0: Double, _ a1: Double, _ a2: Double) {
        self.b0 = b0 / a0
        self.b1 = b1 / a0
        self.b2 = b2 / a0
        self.a1 = a1 / a0
        self.a2 = a2 / a0
    }

    public static func peaking(frequency: Double, gainDb: Double, q: Double, sampleRate: Double) -> Biquad {
        let (a, cosW, alpha) = terms(frequency, gainDb, q, sampleRate)
        return Biquad(1 + alpha * a, -2 * cosW, 1 - alpha * a, 1 + alpha / a, -2 * cosW, 1 - alpha / a)
    }

    public static func lowShelf(frequency: Double, gainDb: Double, q: Double, sampleRate: Double) -> Biquad {
        let (a, cosW, alpha) = terms(frequency, gainDb, q, sampleRate)
        let twoSqrtAAlpha = 2 * a.squareRoot() * alpha
        return Biquad(
            a * ((a + 1) - (a - 1) * cosW + twoSqrtAAlpha),
            2 * a * ((a - 1) - (a + 1) * cosW),
            a * ((a + 1) - (a - 1) * cosW - twoSqrtAAlpha),
            (a + 1) + (a - 1) * cosW + twoSqrtAAlpha,
            -2 * ((a - 1) + (a + 1) * cosW),
            (a + 1) + (a - 1) * cosW - twoSqrtAAlpha
        )
    }

    public static func highShelf(frequency: Double, gainDb: Double, q: Double, sampleRate: Double) -> Biquad {
        let (a, cosW, alpha) = terms(frequency, gainDb, q, sampleRate)
        let twoSqrtAAlpha = 2 * a.squareRoot() * alpha
        return Biquad(
            a * ((a + 1) + (a - 1) * cosW + twoSqrtAAlpha),
            -2 * a * ((a - 1) + (a + 1) * cosW),
            a * ((a + 1) + (a - 1) * cosW - twoSqrtAAlpha),
            (a + 1) - (a - 1) * cosW + twoSqrtAAlpha,
            2 * ((a - 1) - (a + 1) * cosW),
            (a + 1) - (a - 1) * cosW - twoSqrtAAlpha
        )
    }

    public static func lowPass(frequency: Double, q: Double, sampleRate: Double) -> Biquad {
        let (cosW, alpha) = passTerms(frequency, q, sampleRate)
        return Biquad((1 - cosW) / 2, 1 - cosW, (1 - cosW) / 2, 1 + alpha, -2 * cosW, 1 - alpha)
    }

    public static func highPass(frequency: Double, q: Double, sampleRate: Double) -> Biquad {
        let (cosW, alpha) = passTerms(frequency, q, sampleRate)
        return Biquad((1 + cosW) / 2, -(1 + cosW), (1 + cosW) / 2, 1 + alpha, -2 * cosW, 1 - alpha)
    }

    /// Magnitude of the section at one frequency, in dB.
    public func magnitudeDb(atFrequency frequency: Double, sampleRate: Double) -> Double {
        let w = 2 * Double.pi * frequency / sampleRate
        let numerator = (
            re: b0 + b1 * cos(w) + b2 * cos(2 * w),
            im: -(b1 * sin(w) + b2 * sin(2 * w))
        )
        let denominator = (
            re: 1 + a1 * cos(w) + a2 * cos(2 * w),
            im: -(a1 * sin(w) + a2 * sin(2 * w))
        )
        let ratio =
            (numerator.re * numerator.re + numerator.im * numerator.im)
            / (denominator.re * denominator.re + denominator.im * denominator.im)
        return 10 * log10(ratio)
    }

    private static func terms(_ frequency: Double, _ gainDb: Double, _ q: Double, _ sampleRate: Double)
        -> (a: Double, cosW: Double, alpha: Double)
    {
        let w = 2 * Double.pi * frequency / sampleRate
        return (pow(10, gainDb / 40), cos(w), sin(w) / (2 * q))
    }

    private static func passTerms(_ frequency: Double, _ q: Double, _ sampleRate: Double) -> (
        cosW: Double, alpha: Double
    ) {
        let w = 2 * Double.pi * frequency / sampleRate
        return (cos(w), sin(w) / (2 * q))
    }
}
