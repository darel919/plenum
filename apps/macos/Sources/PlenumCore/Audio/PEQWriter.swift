// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Writes a parametric EQ profile as EqualizerAPO text, the form `PEQParser` reads back.
public enum PEQWriter {
    public static func text(for profile: PEQProfile) -> String {
        var lines = ["Preamp: \(profile.preampDb) dB"]
        for (index, filter) in profile.filters.enumerated() {
            lines.append(
                "Filter \(index + 1): ON \(filter.kind.rawValue) Fc \(filter.frequency) Hz Gain \(filter.gainDb) dB Q \(filter.q)"
            )
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
