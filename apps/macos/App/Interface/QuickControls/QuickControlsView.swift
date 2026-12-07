// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import SwiftUI

/// The menu bar popover: the selected device's quick controls, and a button that opens the window.
struct QuickControlsView: View {
    static let width: CGFloat = 320

    let directory: DeviceDirectory
    let openWindow: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            if directory.available.count > 1 {
                Picker("Device", selection: selection) {
                    ForEach(directory.available, id: \.deviceID) { Text($0.shortName).tag(Optional($0.deviceID)) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            if let device = directory.selected {
                device.makeQuickControlsView().id(device.deviceID)
            }
            Button("Open Plenum", action: openWindow)
                .buttonStyle(.glass)
                .controlSize(.large)
        }
        .padding(16)
        .frame(width: Self.width)
    }

    private var selection: Binding<String?> {
        Binding(
            get: { directory.selected?.deviceID },
            set: { id in id.map { directory.select(deviceID: $0) } })
    }
}
