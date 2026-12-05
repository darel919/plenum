// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The TW230's 10-band hardware EQ. Each band takes one of 21 slider positions,
/// which map to the dB steps in `gainPositionsDb`. A curve is written as ten
/// `EF 20 95` frames, one per band, each carrying the master gain for the curve.
public struct EqualizerCurve: Equatable, Sendable, Codable {
    public static let bandsHz: [Double] = [31.5, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    public static let q = 0.7
    public static let gainPositionsDb: [Double] = [
        -6, -5, -4, -3.5, -3, -2.5, -2, -1.5, -1, -0.5, 0,
        0.5, 1, 1.5, 2, 2.5, 3, 3.5, 4, 5, 6,
    ]
    /// Indexed by the highest slider position + 10 (flat reads index 10).
    public static let masterGainByPeakDb: [Double] = [
        -11, -11, -11, -11, -11, -11, -11, -11, -11, -11, -11,
        -11, -11, -11, -11, -11, -11, -11.5, -12, -13, -14,
    ]

    public let gainsDb: [Double]

    public init(gainsDb: [Double]) throws {
        guard gainsDb.count == Self.bandsHz.count,
            gainsDb.allSatisfy({ Self.gainPositionsDb.contains($0) })
        else {
            throw EqualizerError.invalidGains
        }
        self.gainsDb = gainsDb
    }

    /// Snaps arbitrary gains to the nearest slider position the device accepts.
    public static func snapped(_ gains: [Double]) throws -> EqualizerCurve {
        try EqualizerCurve(gainsDb: gains.map(nearestPosition))
    }

    public static func nearestPosition(_ gain: Double) -> Double {
        gainPositionsDb.min { abs($0 - gain) < abs($1 - gain) } ?? 0
    }

    public var masterGainDb: Double {
        let highest = gainsDb.map { Self.gainPositionsDb.firstIndex(of: $0) ?? 10 }.max() ?? 10
        return Self.masterGainByPeakDb[highest]
    }

    public func bandFrames() throws -> [EFFrame] {
        let count = UInt8(Self.bandsHz.count)
        return try gainsDb.indices.map { index in
            try EFFrame(
                command: Opcode.equalizerWrite.rawValue,
                payload: [count, UInt8(index + 1)]
                    + Self.signed16(masterGainDb * 60)
                    + Self.unsigned16(Self.bandsHz[index] * 3)
                    + Self.signed16(gainsDb[index] * 60)
                    + Self.unsigned16(Self.q * 4096)
            )
        }
    }

    static func signed16(_ scaled: Double) -> [UInt8] {
        let value = Int16(clamping: Int(scaled.rounded()))
        return [UInt8(UInt16(bitPattern: value) >> 8), UInt8(UInt16(bitPattern: value) & 0xFF)]
    }

    static func unsigned16(_ scaled: Double) -> [UInt8] {
        let value = UInt16(clamping: Int(scaled))
        return [UInt8(value >> 8), UInt8(value & 0xFF)]
    }
}

public enum EqualizerError: Error, Equatable {
    case invalidGains
}
