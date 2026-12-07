// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumPlatform
import SwiftUI

struct FeaturesSection: View {
    let model: EarbudModel

    var body: some View {
        Section("Features") {
            switchRow(
                "Game Mode", detail: "50 ms latency", symbol: "gamecontroller.fill", color: .indigo,
                available: model.state.gameMode != nil,
                isOn: Binding(
                    get: { model.state.gameMode ?? false },
                    set: { model.perform(.setGameMode($0)) }))
            switchRow(
                "LDAC Hi-Res", detail: model.state.ldac == true ? "High-resolution audio on" : "Single host only",
                symbol: "waveform", color: .pink, available: model.state.ldac != nil,
                isOn: Binding(
                    get: { model.state.ldac ?? false },
                    set: { model.perform(.setLDAC($0, base: model.state.qualityBits ?? 0)) }))
            switchRow(
                "Connect to Two Devices", detail: "Multipoint", symbol: "laptopcomputer.and.iphone", color: .blue,
                available: model.state.multipoint != nil,
                isOn: Binding(
                    get: { model.state.multipoint ?? false },
                    set: { model.perform(.setMultipoint($0)) }))
            FindEarbudsRow(model: model)
        }
    }

    private func switchRow(
        _ title: String, detail: String, symbol: String, color: Color, available: Bool, isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            SettingLabel(title: title, detail: available ? detail : "Unavailable", symbol: symbol, color: color)
        }
        .disabled(!available)
    }
}
