// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumPlatform
import SwiftUI

/// Plays the earbuds' find sound, which is loud enough to hurt hearing at close range. Starting it needs a
/// confirmation, and stopping it never does.
struct FindEarbudsRow: View {
    let model: EarbudModel
    @State private var confirming = false

    private var isRinging: Bool { model.state.ringing?.isEmpty == false }

    var body: some View {
        LabeledContent {
            if isRinging {
                Button("Stop", role: .destructive) { model.perform(.setFind([])) }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
            } else {
                Button("Play Sound…") { confirming = true }
                    .disabled(model.state.ringing == nil)
            }
        } label: {
            SettingLabel(
                title: "Find Earbuds", detail: isRinging ? "Playing a loud sound" : "Play a sound to locate them",
                symbol: "magnifyingglass", color: .orange)
        }
        .confirmationDialog("Take the earbuds out of your ears first", isPresented: $confirming) {
            Button("Play Loud Sound", role: .destructive) { model.perform(.setFind([.left, .right])) }
        } message: {
            Text(
                "Find Earbuds plays a very loud sound. Never wear the earbuds or hold them near your ears while it plays. It can damage your hearing."
            )
        }
    }
}
