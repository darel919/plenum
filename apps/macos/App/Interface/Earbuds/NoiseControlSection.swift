// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

struct NoiseControlSection: View {
    let model: EarbudModel

    var body: some View {
        Section("Noise Control") {
            Picker("Mode", selection: mode) {
                ForEach(NoiseMode.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .sensoryFeedback(.selection, trigger: model.state.noise)

            switch model.state.noise {
            case .anc?:
                Picker("Cancellation", selection: cancelMode) {
                    ForEach(CancelMode.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
            case .ambient?:
                Picker("Ambient Sound", selection: ambientMode) {
                    ForEach(AmbientMode.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
            default:
                EmptyView()
            }
        }
    }

    private var mode: Binding<NoiseMode?> {
        Binding(
            get: { model.state.noise },
            set: { mode in mode.map { model.perform(.setNoise($0)) } })
    }

    private var cancelMode: Binding<CancelMode?> {
        Binding(
            get: { model.state.cancelMode },
            set: { mode in mode.map { model.perform(.setCancelMode($0)) } })
    }

    private var ambientMode: Binding<AmbientMode?> {
        Binding(
            get: { model.state.ambient },
            set: { mode in mode.map { model.perform(.setAmbient($0)) } })
    }
}
