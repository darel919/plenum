// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

public struct PEQFilter: Equatable, Sendable {
    public enum Kind: String, Sendable, Codable {
        case peak = "PK"
        case lowShelf = "LS"
        case highShelf = "HS"
        case lowPass = "LP"
        case highPass = "HP"
    }

    public let kind: Kind
    public let frequency: Double
    public let gainDb: Double
    public let q: Double

    public init(kind: Kind, frequency: Double, gainDb: Double, q: Double) {
        self.kind = kind
        self.frequency = frequency
        self.gainDb = gainDb
        self.q = q
    }

    /// Magnitude of this filter at one frequency, in dB.
    public func responseDb(atFrequency f: Double, sampleRate: Double) -> Double {
        biquad(sampleRate: sampleRate).magnitudeDb(atFrequency: f, sampleRate: sampleRate)
    }

    private func biquad(sampleRate: Double) -> Biquad {
        switch kind {
        case .peak: .peaking(frequency: frequency, gainDb: gainDb, q: q, sampleRate: sampleRate)
        case .lowShelf: .lowShelf(frequency: frequency, gainDb: gainDb, q: q, sampleRate: sampleRate)
        case .highShelf: .highShelf(frequency: frequency, gainDb: gainDb, q: q, sampleRate: sampleRate)
        case .lowPass: .lowPass(frequency: frequency, q: q, sampleRate: sampleRate)
        case .highPass: .highPass(frequency: frequency, q: q, sampleRate: sampleRate)
        }
    }
}

/// A parametric EQ preset as imported from AutoEQ or EqualizerAPO.
public struct PEQProfile: Equatable, Sendable {
    public var preampDb: Double
    public var filters: [PEQFilter]

    public init(preampDb: Double = 0, filters: [PEQFilter]) {
        self.preampDb = preampDb
        self.filters = filters
    }
}
