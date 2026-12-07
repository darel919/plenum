// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import SwiftUI

/// One row per gesture with a menu for each earbud, then the switches that turn touch off per side.
/// SafetyPolicy validates each edit when the controller sends it.
struct TouchControlsSection: View {
    private static let menuWidth: CGFloat = 170

    let model: EarbudModel

    var body: some View {
        Section("Touch Controls") {
            Grid(alignment: .trailing, horizontalSpacing: 12, verticalSpacing: 10) {
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    ForEach(Earbud.allCases, id: \.self) { earbud in
                        Text(earbud.title).font(.caption).foregroundStyle(.secondary)
                            .frame(width: Self.menuWidth, alignment: .trailing)
                    }
                }
                ForEach(TouchGesture.allCases, id: \.self) { gesture in
                    GridRow {
                        Text(gesture.title).frame(maxWidth: .infinity, alignment: .leading)
                        ForEach(Earbud.allCases, id: \.self) { earbud in
                            actionMenu(gesture: gesture, earbud: earbud)
                        }
                    }
                }
            }
            ForEach(Earbud.allCases, id: \.self) { earbud in
                Toggle("Turn Off Touch on \(earbud.title) Earbud", isOn: touchOff(earbud))
                    .disabled(model.state.touchOff == nil)
            }
        }
    }

    private func actionMenu(gesture: TouchGesture, earbud: Earbud) -> some View {
        Picker(earbud.title, selection: action(gesture: gesture, earbud: earbud)) {
            ForEach(TouchAction.offered(for: gesture), id: \.self) { Text($0.menuTitle).tag($0) }
        }
        .labelsHidden()
        .frame(width: Self.menuWidth, alignment: .trailing)
        .disabled(model.state.touchMap == nil)
        .accessibilityLabel("\(gesture.title), \(earbud.title) earbud")
    }

    private func action(gesture: TouchGesture, earbud: Earbud) -> Binding<TouchAction> {
        Binding(
            get: { model.state.touchMap?.action(gesture, on: earbud) ?? .none },
            set: { action in
                guard let map = model.state.touchMap else { return }
                model.perform(.setTouchMap(map.setting(action, for: gesture, on: earbud)))
            })
    }

    private func touchOff(_ earbud: Earbud) -> Binding<Bool> {
        Binding(
            get: { model.state.touchOff?.contains(earbud) == true },
            set: { off in
                var sides = model.state.touchOff ?? []
                if off { sides.insert(earbud) } else { sides.remove(earbud) }
                model.perform(.setTouchOff(sides))
            })
    }
}
