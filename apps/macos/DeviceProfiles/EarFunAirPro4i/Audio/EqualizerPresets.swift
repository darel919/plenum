// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Built-in curves for the TW230's ten bands. Every value is one of the device's slider steps.
/// They are starting points, not measured targets.
public enum EqualizerPresets {
    public static let all: [NamedBandCurve] = [
        NamedBandCurve(name: "Flat", gainsDb: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        NamedBandCurve(name: "Bass Boost", gainsDb: [4, 3.5, 2.5, 1, 0, 0, 0, 0, 0, 0]),
        NamedBandCurve(name: "Vocal", gainsDb: [-2, -1.5, -1, 0, 1, 2, 2.5, 2, 1, 0]),
        NamedBandCurve(name: "Treble Boost", gainsDb: [0, 0, 0, 0, 0, 0, 1, 2, 3, 4]),
        NamedBandCurve(name: "Late Night", gainsDb: [-1, -1.5, -1.5, -1, 0, 0.5, 0.5, 0, -0.5, -1]),
    ]
}
