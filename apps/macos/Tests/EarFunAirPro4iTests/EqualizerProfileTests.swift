// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumCore
import Testing

struct EqualizerPresetTests {
    @Test func everyPresetIsAValidDeviceCurve() throws {
        for preset in EqualizerPresets.all {
            _ = try EqualizerCurve(gainsDb: preset.gainsDb)
        }
    }

    @Test func flatPresetLeavesEveryBandAtZero() {
        let flat = EqualizerPresets.all.first { $0.name == "Flat" }
        #expect(flat?.gainsDb == Array(repeating: 0, count: EqualizerCurve.bandsHz.count))
    }
}

struct EqualizerExportImportTests {
    @Test func exportedCurveImportsBackWithinOneSliderStep() throws {
        let vocal = try #require(EqualizerPresets.all.first { $0.name == "Vocal" })
        let original = try EqualizerCurve(gainsDb: vocal.gainsDb)
        let imported = try AutoEQSolver.curve(for: PEQParser.parse(text: PEQWriter.text(for: original.peqProfile)))
        for (saved, loaded) in zip(original.gainsDb, imported.gainsDb) {
            #expect(abs(saved - loaded) <= 0.5)
        }
    }
}
