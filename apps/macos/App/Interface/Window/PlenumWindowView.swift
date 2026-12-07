// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import SwiftUI

/// The window content: the devices in a sidebar, the selected device's settings beside it.
struct PlenumWindowView: View {
    let directory: DeviceDirectory

    var body: some View {
        NavigationSplitView {
            DeviceSidebar(directory: directory)
        } detail: {
            switch directory.selected {
            case .earbuds?:
                EarbudDetailView(model: directory.earbuds)
            case .speaker?:
                SpeakerDetailView(model: directory.speaker)
            case nil:
                ContentUnavailableView("No Devices", systemImage: "earbuds")
            }
        }
    }
}
