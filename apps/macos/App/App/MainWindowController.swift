// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

/// The main window, which holds every device control at a size that fits them. Its content is built when the
/// window opens and released when it closes, like the popover.
@MainActor
final class MainWindowController: NSObject, NSWindowDelegate {
    /// Runs when a new window opens, so speaker discovery runs only while the window is visible.
    var onWillShow: (() -> Void)?
    var onDidClose: (() -> Void)?

    private let makeHUD: () -> HUDViewController
    private var window: NSWindow?
    private var hud: HUDViewController?

    init(makeHUD: @escaping () -> HUDViewController) {
        self.makeHUD = makeHUD
        super.init()
    }

    /// Opens the window, or brings it forward when it is already open.
    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }
        let hud = makeHUD()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 680),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Plenum"
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 420, height: 420)
        window.delegate = self
        window.contentView = scrollView(wrapping: hud.view)
        window.center()
        self.hud = hud
        self.window = window
        onWillShow?()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func windowWillClose(_ notification: Notification) {
        hud?.unbind()
        hud = nil
        window?.contentView = nil
        window?.delegate = nil
        window = nil
        onDidClose?()
    }

    /// The controls can be taller than the screen, so the HUD scrolls inside the window and keeps the window's width.
    private func scrollView(wrapping document: NSView) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.documentView = document
        document.translatesAutoresizingMaskIntoConstraints = false
        document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor).isActive = true
        return scroll
    }
}
