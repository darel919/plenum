// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i

/// Per-earbud gesture mapping: one popup per gesture and side, plus touch-off switches.
/// Edits are validated by SafetyPolicy when the controller sends them.
@MainActor
final class TouchPanel: NSView {
    var onMapChange: ((TouchMap) -> Void)?
    var onTouchOff: ((Set<Earbud>) -> Void)?

    private var popups: [[NSPopUpButton]] = []
    private let touchOffButtons = Earbud.allCases.map { earbud in
        NSButton(
            checkboxWithTitle: earbud == .left ? "Touch off · Left" : "Touch off · Right", target: nil, action: nil)
    }
    private var currentMap: TouchMap?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let grid = NSGridView()
        grid.rowSpacing = 6
        grid.columnSpacing = 8
        grid.addRow(with: ["", "Left", "Right"].map { NSTextField(labelWithString: $0) })
        for gesture in TouchGesture.allCases {
            let row = Earbud.allCases.map { earbud -> NSPopUpButton in
                let popup = NSPopUpButton(frame: .zero, pullsDown: false)
                popup.controlSize = .small
                popup.tag = gesture.rawValue * 2 + earbud.rawValue
                popup.target = self
                popup.action = #selector(actionChanged(_:))
                return popup
            }
            popups.append(row)
            grid.addRow(with: [NSTextField(labelWithString: Self.gestureName(gesture))] + row)
        }
        for (index, button) in touchOffButtons.enumerated() {
            button.tag = index
            button.target = self
            button.action = #selector(touchOffChanged(_:))
        }
        let switches = NSStackView(views: touchOffButtons)
        switches.spacing = 12
        let column = NSStackView(views: [grid, switches])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 8
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            column.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            column.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
        ])
        for gesture in TouchGesture.allCases {
            for earbud in Earbud.allCases {
                let popup = popups[gesture.rawValue][earbud.rawValue]
                popup.addItems(withTitles: TouchAction.offered(for: gesture).map(Self.actionName))
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func apply(state: EarbudState) {
        currentMap = state.touchMap
        for gesture in TouchGesture.allCases {
            for earbud in Earbud.allCases {
                let popup = popups[gesture.rawValue][earbud.rawValue]
                popup.isEnabled = state.touchMap != nil
                let action = state.touchMap?.action(gesture, on: earbud) ?? .none
                let index = TouchAction.offered(for: gesture).firstIndex(of: action) ?? 0
                popup.selectItem(at: index)
            }
        }
        for (index, button) in touchOffButtons.enumerated() {
            let earbud = Earbud.allCases[index]
            button.isEnabled = state.touchOff != nil
            button.state = state.touchOff?.contains(earbud) == true ? .on : .off
        }
    }

    @objc private func actionChanged(_ sender: NSPopUpButton) {
        guard let map = currentMap else { return }
        let gesture = TouchGesture(rawValue: sender.tag / 2) ?? .single
        let earbud = Earbud(rawValue: sender.tag % 2) ?? .left
        let offered = TouchAction.offered(for: gesture)
        guard offered.indices.contains(sender.indexOfSelectedItem) else { return }
        let updated = map.setting(offered[sender.indexOfSelectedItem], for: gesture, on: earbud)
        currentMap = updated
        onMapChange?(updated)
    }

    @objc private func touchOffChanged(_ sender: NSButton) {
        let off = Set(Earbud.allCases.filter { touchOffButtons[$0.rawValue].state == .on })
        onTouchOff?(off)
    }

    private static func gestureName(_ gesture: TouchGesture) -> String {
        switch gesture {
        case .single: "Single"
        case .double: "Double"
        case .triple: "Triple"
        case .hold: "Hold"
        }
    }

    static func actionName(_ action: TouchAction) -> String {
        switch action {
        case .none: "None"
        case .playPause: "Play / Pause"
        case .volumeUp: "Volume up"
        case .volumeDown: "Volume down"
        case .previous: "Previous"
        case .next: "Next"
        case .voiceAssistant: "Voice assistant"
        case .gameMode: "Game mode"
        case .noiseControl: "Noise control"
        case .ancOff: "ANC off"
        case .powerOff: "Power off"
        case .callRepeat: "Call repeat"
        case .spatialAudio: "Spatial audio"
        case .ambientOff: "Ambient off"
        case .ancAmbient: "ANC / Ambient"
        }
    }
}
