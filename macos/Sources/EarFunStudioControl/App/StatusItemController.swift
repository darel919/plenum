// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunCore

/// The menu bar icon. It shows the noise mode at a glance; a right click opens the menu.
@MainActor
final class StatusItemController {
    var onClick: ((NSStatusBarButton) -> Void)?
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let controller: EarbudController
    private let menu: NSMenu

    var button: NSStatusBarButton? { item.button }

    init(controller: EarbudController, menu: NSMenu) {
        self.controller = controller
        self.menu = menu
        guard let button = item.button else { return }
        button.target = self
        button.action = #selector(buttonPressed(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        controller.addObserver { [weak self] in self?.refresh() }
        refresh()
    }

    func refresh() {
        let symbol: String
        switch controller.state.noise {
        case .ambient?: symbol = "waveform"
        case .anc?: symbol = "shield.lefthalf.filled"
        default: symbol = "earbuds"
        }
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: TW230Model.displayName)
            ?? NSImage(systemSymbolName: "earbuds", accessibilityDescription: TW230Model.displayName)
        image?.isTemplate = true
        item.button?.image = image
        item.button?.toolTip = controller.notice ?? TW230Model.displayName
    }

    @objc private func buttonPressed(_ sender: NSStatusBarButton) {
        if let event = NSApp.currentEvent, event.type == .rightMouseUp {
            NSMenu.popUpContextMenu(menu, with: event, for: sender)
        } else {
            onClick?(sender)
        }
    }
}
