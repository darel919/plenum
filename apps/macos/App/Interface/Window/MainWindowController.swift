// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import SwiftUI

/// The main window. Its content is built when the window opens and released when it closes, so a closed window
/// holds no device observers.
@MainActor
final class MainWindowController: NSObject, NSWindowDelegate {
    /// Runs when a new window opens, so speaker discovery runs only while the window is visible.
    var onWillShow: (() -> Void)?
    var onDidClose: (() -> Void)?

    private static let frameName = "PlenumMainWindow"

    private let makeDirectory: () -> DeviceDirectory
    private var window: NSWindow?
    private var directory: DeviceDirectory?

    init(makeDirectory: @escaping () -> DeviceDirectory) {
        self.makeDirectory = makeDirectory
        super.init()
    }

    /// Opens the window, or brings it forward when it is already open.
    func show() {
        if let window {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }
        let directory = makeDirectory()
        directory.bind()
        let content = NSHostingController(rootView: PlenumWindowView(directory: directory))
        content.sizingOptions = []
        let window = NSWindow(contentViewController: content)
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.title = "Plenum"
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 860, height: 680))
        window.minSize = NSSize(width: 680, height: 460)
        window.delegate = self
        if !window.setFrameUsingName(Self.frameName) { window.center() }
        window.setFrameAutosaveName(Self.frameName)
        self.directory = directory
        self.window = window
        onWillShow?()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func windowWillClose(_ notification: Notification) {
        directory?.unbind()
        directory = nil
        window?.contentViewController = nil
        window?.delegate = nil
        window = nil
        onDidClose?()
    }
}
