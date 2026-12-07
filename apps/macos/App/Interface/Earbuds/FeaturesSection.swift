// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

struct FeaturesSection: View {
    let model: EarbudModel

    var body: some View {
        Section("Features") {
            switchRow(
                "Game Mode", detail: "50 ms latency", symbol: "gamecontroller.fill", color: .indigo,
                isOn: model.state.gameMode
            ) { model.perform(.setGameMode($0)) }
            switchRow(
                "LDAC Hi-Res", detail: model.state.ldac == true ? "High-resolution audio on" : "Single host only",
                symbol: "waveform", color: .pink, isOn: model.state.ldac
            ) { model.perform(.setLDAC($0, base: model.state.qualityBits ?? 0)) }
            switchRow(
                "Connect to Two Devices", detail: "Multipoint", symbol: "laptopcomputer.and.iphone", color: .blue,
                isOn: model.state.multipoint
            ) { model.perform(.setMultipoint($0)) }
            switchRow(
                "Find Earbuds", detail: model.state.ringing?.isEmpty == false ? "Ringing" : "Play a chirp",
                symbol: "magnifyingglass", color: .orange, isOn: model.state.ringing.map { !$0.isEmpty }
            ) { model.perform(.setFind($0 ? [.left, .right] : [])) }
        }
    }

    private func switchRow(
        _ title: String, detail: String, symbol: String, color: Color, isOn: Bool?,
        set: @escaping @MainActor @Sendable (Bool) -> Void
    ) -> some View {
        Toggle(isOn: Binding(get: { isOn ?? false }, set: set)) {
            SettingLabel(title: title, detail: isOn == nil ? "Unavailable" : detail, symbol: symbol, color: color)
        }
        .disabled(isOn == nil)
    }
}
