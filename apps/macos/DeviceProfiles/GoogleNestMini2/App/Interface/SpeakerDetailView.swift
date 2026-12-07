// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2
import PlenumPlatform
import SwiftUI

/// The Google Cast speaker page: pick a discovered speaker, set its volume, mute it, play Mac audio on it.
struct SpeakerDetailView: View {
    let model: SpeakerModel

    var body: some View {
        Form {
            Section {
                SpeakerHero(model: model)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            if !model.receivers.isEmpty {
                Section("Speaker") {
                    Picker("Output", selection: receiver) {
                        Text("Choose…").tag(String?.none)
                        ForEach(model.receiverNames, id: \.self) { Text($0).tag(Optional($0)) }
                    }
                }
                Section("Sound") {
                    HStack(spacing: 10) {
                        Image(systemName: "speaker.fill").foregroundStyle(.secondary)
                        Slider(value: volume, in: 0...1)
                        Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                    }
                    .disabled(!model.isConnected)
                    Toggle("Mute", isOn: Binding(get: { model.isMuted }, set: { model.setMuted($0) }))
                        .disabled(!model.isConnected)
                    Toggle(isOn: Binding(get: { model.isPlayingMacAudio }, set: { model.setMacAudio($0) })) {
                        SettingLabel(
                            title: "Play Mac Audio", detail: "24-bit FLAC over the network",
                            symbol: "laptopcomputer", color: .blue)
                    }
                    .disabled(!model.isConnected && model.macAudio == .off)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(NestProfile.manifest.identity.displayName)
    }

    private var receiver: Binding<String?> {
        Binding(get: { model.connectedReceiverName }, set: { model.selectReceiver(named: $0) })
    }

    private var volume: Binding<Double> {
        Binding(get: { model.volumeLevel }, set: { model.setVolume($0) })
    }
}

private struct SpeakerHero: View {
    let model: SpeakerModel

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "homepodmini.fill")
                .font(.system(size: 54, weight: .light))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(spacing: 3) {
                Text(NestProfile.manifest.identity.displayName).font(.title2.weight(.semibold))
                Text(model.statusText).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}
