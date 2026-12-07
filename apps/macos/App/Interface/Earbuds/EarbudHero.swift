// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

/// The top of the earbud page: the name, the link status, and the three batteries while connected.
struct EarbudHero: View {
    let model: EarbudModel
    @Binding var showingChooser: Bool

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "earbuds")
                .font(.system(size: 54, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(spacing: 3) {
                Text(TW230Model.displayName).font(.title2.weight(.semibold))
                Text(statusText).font(.subheadline).foregroundStyle(.secondary)
                if let notice = model.notice {
                    Text(notice).font(.caption).foregroundStyle(.orange).multilineTextAlignment(.center)
                }
            }
            content
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    @ViewBuilder private var content: some View {
        if model.isConnected {
            HStack(spacing: 32) {
                BatteryRing(caption: "Left", percent: model.state.batteryLeft)
                BatteryRing(caption: "Right", percent: model.state.batteryRight)
                BatteryRing(caption: "Case", percent: model.state.caseBattery)
            }
            Text("Codec · \(model.state.codec?.label ?? "—")")
                .font(.caption.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.quaternary, in: Capsule())
        } else if !model.needsChoice {
            HStack {
                Button("Connect") { model.connect() }
                    .buttonStyle(.borderedProminent)
                    .disabled(model.isConnecting)
                Button(showingChooser ? "Done" : "Change Earbuds…") { showingChooser.toggle() }
            }
            .controlSize(.large)
        }
    }

    private var statusText: String {
        switch model.connection {
        case .disconnected: "Not Connected"
        case .connecting: "Connecting…"
        case .connected(let name): "Connected to \(name)"
        case .failed(let message): message
        }
    }
}
