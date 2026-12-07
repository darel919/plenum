// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import SwiftUI

/// The paired Bluetooth devices, so the user can pick the earbuds. Names only help the user choose;
/// the choice is stored by address.
struct EarbudChooserSection: View {
    let model: EarbudModel
    let onChosen: () -> Void
    @State private var devices: [PairedDevice] = []

    var body: some View {
        Section("Choose Your Earbuds") {
            if devices.isEmpty {
                Text("No paired Bluetooth devices. Pair the earbuds in System Settings first.")
                    .foregroundStyle(.secondary)
            }
            ForEach(devices) { device in
                Button {
                    model.chooseEarbuds(address: device.id)
                    onChosen()
                } label: {
                    HStack {
                        Label(device.name, systemImage: "earbuds")
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .onAppear { devices = PairedDevice.all() }
    }
}

struct PairedDevice: Identifiable {
    let id: String
    let name: String

    static func all() -> [PairedDevice] {
        PairedEarbudFinder.pairedDevices().compactMap { device in
            guard let address = device.addressString, let name = device.name else { return nil }
            return PairedDevice(id: address, name: name)
        }
    }
}
