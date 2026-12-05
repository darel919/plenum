// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

extension EqualizerCurve {
    /// The curve as a parametric profile, so it can be saved in EqualizerAPO form and read back
    /// through `AutoEQSolver` to the same ten bands.
    public var peqProfile: PEQProfile {
        PEQProfile(
            filters: zip(Self.bandsHz, gainsDb).map { frequency, gain in
                PEQFilter(kind: .peak, frequency: frequency, gainDb: gain, q: Self.q)
            })
    }
}
