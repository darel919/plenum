// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import GoogleNestMini2
import SwiftUI

struct DeviceSidebar: View {
    let directory: DeviceDirectory

    var body: some View {
        List(selection: selection) {
            Section("Devices") {
                ForEach(directory.available) { kind in
                    row(for: kind).tag(kind)
                }
            }
        }
        .navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 280)
    }

    private var selection: Binding<DeviceKind?> {
        Binding(
            get: { directory.selected },
            set: { kind in kind.map { directory.select($0) } })
    }

    @ViewBuilder
    private func row(for kind: DeviceKind) -> some View {
        switch kind {
        case .earbuds:
            Label {
                VStack(alignment: .leading, spacing: 1) {
                    Text(TW230Model.displayName)
                    Text(earbudSubtitle).font(.caption).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "earbuds")
            }
        case .speaker:
            Label {
                VStack(alignment: .leading, spacing: 1) {
                    Text(NestProfile.manifest.identity.displayName)
                    Text(speakerSubtitle).font(.caption).foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "homepodmini")
            }
        }
    }

    private var earbudSubtitle: String {
        let earbuds = directory.earbuds
        guard earbuds.isConnected else { return earbuds.isConnecting ? "Connecting…" : "Not Connected" }
        let state = earbuds.state
        let levels = [state.batteryLeft, state.batteryRight].compactMap { $0 }
        return levels.min().map { "Battery \($0)%" } ?? "Connected"
    }

    private var speakerSubtitle: String {
        directory.speaker.connectedReceiver?.identity.friendlyName ?? "Not Connected"
    }
}
