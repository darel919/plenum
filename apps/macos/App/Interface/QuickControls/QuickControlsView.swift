// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

/// The menu bar popover: the controls that matter at a glance, and a button that opens the window.
struct QuickControlsView: View {
    static let width: CGFloat = 320

    let directory: DeviceDirectory
    let openWindow: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            if directory.available.count > 1 {
                Picker("Device", selection: selection) {
                    ForEach(directory.available) { Text($0.shortTitle).tag(Optional($0)) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            switch directory.selected {
            case .earbuds?: EarbudQuickControls(model: directory.earbuds)
            case .speaker?: SpeakerQuickControls(model: directory.speaker)
            case nil: EmptyView()
            }
            Button("Open Plenum", action: openWindow)
                .buttonStyle(.glass)
                .controlSize(.large)
        }
        .padding(16)
        .frame(width: Self.width)
    }

    private var selection: Binding<DeviceKind?> {
        Binding(get: { directory.selected }, set: { kind in kind.map { directory.select($0) } })
    }
}

extension DeviceKind {
    fileprivate var shortTitle: String {
        switch self {
        case .earbuds: "Earbuds"
        case .speaker: "Speaker"
        }
    }
}
