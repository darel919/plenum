// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

struct EarbudSettingsSection: View {
    let model: EarbudModel
    @State private var confirmingPowerOff = false

    var body: some View {
        Section("Earbuds") {
            Picker("Voice Prompts", selection: voicePrompt) {
                ForEach(VoicePromptVolume.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            .disabled(model.state.voicePrompt == nil)
            Picker("Volume Limit", selection: volumeLimit) {
                ForEach(VolumeLimit.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            .disabled(model.state.volumeLimit == nil)
            Picker("Auto Power Off", selection: autoOff) {
                ForEach(AutoOffTimer.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            .disabled(model.state.autoOff == nil)
            Button("Power Off Earbuds…", role: .destructive) { confirmingPowerOff = true }
                .foregroundStyle(.red)
                .confirmationDialog("Power off the earbuds?", isPresented: $confirmingPowerOff) {
                    Button("Power Off", role: .destructive) { model.perform(.powerOff) }
                } message: {
                    Text("You will need to turn them back on by opening the case or pressing a button.")
                }
        }
    }

    private var voicePrompt: Binding<VoicePromptVolume?> {
        Binding(
            get: { model.state.voicePrompt },
            set: { value in value.map { model.perform(.setVoicePrompt($0)) } })
    }

    private var volumeLimit: Binding<VolumeLimit?> {
        Binding(
            get: { model.state.volumeLimit },
            set: { value in value.map { model.perform(.setVolumeLimit($0)) } })
    }

    private var autoOff: Binding<AutoOffTimer?> {
        Binding(
            get: { model.state.autoOff },
            set: { value in value.map { model.perform(.setAutoOff($0)) } })
    }
}
