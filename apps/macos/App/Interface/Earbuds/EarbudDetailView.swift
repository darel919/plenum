// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

/// The earbud page. The controls appear while the link is up; before that the page offers to connect.
struct EarbudDetailView: View {
    let model: EarbudModel
    @State private var showingChooser = false

    var body: some View {
        Form {
            Section {
                EarbudHero(model: model, showingChooser: $showingChooser)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            if model.needsChoice || showingChooser {
                EarbudChooserSection(model: model) { showingChooser = false }
            }
            if model.isConnected {
                NoiseControlSection(model: model)
                FeaturesSection(model: model)
                EqualizerSection(model: model)
                TouchControlsSection(model: model)
                EarbudSettingsSection(model: model)
                MacSection(model: model)
                Section {
                    Button("Hex Console…") { model.openConsole() }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(TW230Model.displayName)
        .navigationSubtitle(model.isConnected ? "Connected" : "Not Connected")
    }
}
