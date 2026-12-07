// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private static let showWindowNotification = Notification.Name("com.plenum.show-window")
    private static let windowProcessKey = "windowProcessID"
    private let menuBarOnly: Bool
    private let controller = EarbudController()
    private let nest = NestController()
    private lazy var host = HostFeatures(controller: controller)
    private lazy var console = HexConsoleWindowController(controller: controller)
    private var mainWindow: MainWindowController?
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var popoverDirectory: DeviceDirectory?
    let updates = UpdateController()

    init(menuBarOnly: Bool = false) {
        self.menuBarOnly = menuBarOnly
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if menuBarOnly {
            startMenuBar()
            return
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(showWindow), name: Self.showWindowNotification, object: nil)
        UserDefaults.standard.set(ProcessInfo.processInfo.processIdentifier, forKey: Self.windowProcessKey)
        enableLoginAgentOnFirstLaunch()
        NSApp.mainMenu = MainMenuBuilder.make(target: self)

        let window = MainWindowController(makeDirectory: { [unowned self] in makeDirectory() })
        window.onWillShow = { [weak self] in
            NSApp.setActivationPolicy(.regular)
            self?.nest.startDiscovery()
        }
        window.onDidClose = { [weak self] in
            self?.nest.stopDiscovery()
            NSApp.setActivationPolicy(.accessory)
        }
        mainWindow = window

        host.automation.startIfEnabled()

        controller.start()
        controller.setMenuBarVisible(true)
        updates.checkAtLaunch()
        window.show()
    }

    private func startMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "headphones", accessibilityDescription: "Plenum")
        item.button?.target = self
        item.button?.action = #selector(togglePopover)
        statusItem = item
        controller.start()
    }

    @objc private func togglePopover() {
        if let popover, popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = statusItem?.button else { return }
        let directory = makeDirectory()
        directory.bind()
        let content = NSHostingController(
            rootView: QuickControlsView(
                directory: directory, openWindow: { [weak self] in self?.openWindowFromMenuBar() }))
        content.sizingOptions = .preferredContentSize
        let popover = NSPopover()
        popover.behavior = .transient
        popover.delegate = self
        popover.contentViewController = content
        popoverDirectory = directory
        self.popover = popover
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    func popoverDidClose(_ notification: Notification) {
        popoverDirectory?.unbind()
        popoverDirectory = nil
        popover?.contentViewController = nil
        popover = nil
    }

    private func openWindowFromMenuBar() {
        popover?.performClose(nil)
        let pid = pid_t(UserDefaults.standard.integer(forKey: Self.windowProcessKey))
        if let app = NSRunningApplication(processIdentifier: pid), !app.isTerminated,
            app.bundleIdentifier == Bundle.main.bundleIdentifier
        {
            DistributedNotificationCenter.default().postNotificationName(
                Self.showWindowNotification, object: nil, userInfo: nil, deliverImmediately: true)
            return
        }
        guard let executable = Bundle.main.executableURL else { return }
        let process = Process()
        process.executableURL = executable
        try? process.run()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// Launching Plenum from Finder reaches the menu bar process while the agent has it running. It has no window,
    /// so it opens the window process the same way the menu bar's Open action does.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if menuBarOnly {
            openWindowFromMenuBar()
        } else if !hasVisibleWindows {
            mainWindow?.show()
        }
        return true
    }

    @objc private func showWindow() {
        mainWindow?.show()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if !menuBarOnly {
            UserDefaults.standard.removeObject(forKey: Self.windowProcessKey)
            controller.setMenuBarVisible(false)
        }
    }

    private func makeDirectory() -> DeviceDirectory {
        DeviceDirectory(
            earbuds: EarbudModel(
                controller: controller, host: host, openConsole: { [weak self] in self?.console.show() }),
            speaker: SpeakerModel(nest: nest))
    }

    private static let loginAgentPreparedKey = "loginAgentPrepared"

    /// Runs the agent at login by default. The first launch sets this once, so turning it off in the menu stays off.
    private func enableLoginAgentOnFirstLaunch() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Self.loginAgentPreparedKey) else { return }
        defaults.set(true, forKey: Self.loginAgentPreparedKey)
        setLoginAgent(true)
    }

    private func setLoginAgent(_ enabled: Bool) {
        do {
            try LoginAgentItem.setEnabled(enabled)
        } catch {
            NSLog("Plenum could not change the login agent: \(error)")
        }
    }

    @objc func toggleLoginAgent(_ sender: NSMenuItem) {
        setLoginAgent(!LoginAgentItem.isEnabled)
        sender.state = LoginAgentItem.isEnabled ? .on : .off
    }

    @objc func reconnectEarbuds() {
        Task { await controller.connect() }
    }

    @objc func openConsole() {
        console.show()
    }

    @objc func showAbout() {
        AboutPanel.show()
    }

    @objc func checkForUpdates() {
        updates.checkNow()
    }

    @objc func toggleLaunchCheck(_ sender: NSMenuItem) {
        updates.checksAtLaunch.toggle()
        sender.state = updates.checksAtLaunch ? .on : .off
    }
}
