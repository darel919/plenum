// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import SwiftUI

struct DeviceSidebar: View {
    let directory: DeviceDirectory

    var body: some View {
        List(selection: selection) {
            Section("Devices") {
                ForEach(directory.available, id: \.deviceID) { device in
                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(device.displayName)
                            Text(device.subtitle).font(.caption).foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: device.symbol)
                    }
                    .tag(Optional(device.deviceID))
                }
            }
        }
        .navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 280)
    }

    private var selection: Binding<String?> {
        Binding(
            get: { directory.selected?.deviceID },
            set: { id in id.map { directory.select(deviceID: $0) } })
    }
}
