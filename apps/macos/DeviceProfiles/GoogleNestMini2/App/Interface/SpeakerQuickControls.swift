// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2
import SwiftUI

struct SpeakerQuickControls: View {
    let model: SpeakerModel

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(NestProfile.manifest.identity.displayName).font(.headline)
                Text(model.statusText).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            if !model.receivers.isEmpty {
                Picker("Speaker", selection: receiver) {
                    Text("Choose…").tag(String?.none)
                    ForEach(model.receiverNames, id: \.self) { Text($0).tag(Optional($0)) }
                }
                HStack(spacing: 10) {
                    Image(systemName: model.isMuted ? "speaker.slash.fill" : "speaker.fill").foregroundStyle(.secondary)
                    Slider(value: Binding(get: { model.volumeLevel }, set: { model.setVolume($0) }), in: 0...1)
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary)
                }
                .disabled(!model.isConnected)
            }
        }
    }

    private var receiver: Binding<String?> {
        Binding(get: { model.connectedReceiverName }, set: { model.selectReceiver(named: $0) })
    }
}
