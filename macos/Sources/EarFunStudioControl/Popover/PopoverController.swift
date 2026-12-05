// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

/// Shows the HUD from the menu bar. The popover resizes when a drawer finishes opening.
/// Dragging the popover off the menu bar detaches it into a floating window (PRD §3.2).
@MainActor
final class PopoverController: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private let hud: HUDViewController

    init(hud: HUDViewController) {
        self.hud = hud
        super.init()
        popover.contentViewController = hud
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        hud.onLayoutChange = { [weak self] in self?.resize() }
    }

    func popoverShouldDetach(_ popover: NSPopover) -> Bool {
        true
    }

    func toggle(relativeTo button: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            hud.refresh()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            resize()
        }
    }

    private func resize() {
        popover.contentSize = NSSize(width: HUDViewController.width, height: hud.view.fittingSize.height)
    }
}
