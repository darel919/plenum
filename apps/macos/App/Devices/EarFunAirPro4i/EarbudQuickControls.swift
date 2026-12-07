// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

struct EarbudQuickControls: View {
    let model: EarbudModel

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(TW230Model.displayName).font(.headline)
                Text(statusText).font(.caption).foregroundStyle(.secondary)
            }
            if model.isConnected {
                HStack(spacing: 22) {
                    BatteryRing(caption: "Left", percent: model.state.batteryLeft, diameter: 56)
                    BatteryRing(caption: "Right", percent: model.state.batteryRight, diameter: 56)
                    BatteryRing(caption: "Case", percent: model.state.caseBattery, diameter: 56)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                NoiseModePicker(model: model)
            } else if !model.needsChoice {
                Button("Connect") { model.connect() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(model.isConnecting)
            }
        }
    }

    private var statusText: String {
        switch model.connection {
        case .disconnected: model.needsChoice ? "Open Plenum to choose your earbuds" : "Not Connected"
        case .connecting: "Connecting…"
        case .connected(let name): "Connected to \(name)"
        case .failed(let message): message
        }
    }
}

private struct NoiseModePicker: View {
    let model: EarbudModel

    var body: some View {
        Picker("Noise Control", selection: mode) {
            ForEach(NoiseMode.allCases, id: \.self) { Text($0.shortTitle).tag(Optional($0)) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .controlSize(.large)
        .sensoryFeedback(.selection, trigger: model.state.noise)
    }

    private var mode: Binding<NoiseMode?> {
        Binding(
            get: { model.state.noise },
            set: { mode in mode.map { model.perform(.setNoise($0)) } })
    }
}

extension NoiseMode {
    fileprivate var shortTitle: String { self == .anc ? "ANC" : title }
}
