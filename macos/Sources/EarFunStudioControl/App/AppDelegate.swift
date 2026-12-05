// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunCore

/// Builds the menu bar app: controller, host features, popover, status item, hot key and console.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller = EarbudController()
    private var host: HostFeatures?
    private var console: HexConsoleWindowController?
    private var popover: PopoverController?
    private var statusItem: StatusItemController?
    private var hotKey: HotKeyCenter?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let host = HostFeatures(controller: controller)
        self.host = host
        let console = HexConsoleWindowController(controller: controller)
        self.console = console

        let hud = HUDViewController(controller: controller, host: host, openConsole: { console.show() })
        let popover = PopoverController(hud: hud)
        self.popover = popover

        let statusItem = StatusItemController(controller: controller, menu: makeMenu())
        statusItem.onClick = { button in popover.toggle(relativeTo: button) }
        self.statusItem = statusItem

        let hotKey = HotKeyCenter { [weak self] in self?.toggleFromHotKey() }
        hotKey.register()
        self.hotKey = hotKey

        host.ldacDongle.onHighRateDongle = { [weak self] in self?.enableLDACForDongle() }
        host.ldacDongle.start()
        host.automation.startIfEnabled()
        Task { await controller.connect() }
    }

    private func toggleFromHotKey() {
        guard let button = statusItem?.button else { return }
        popover?.toggle(relativeTo: button)
    }

    private func enableLDACForDongle() {
        let state = controller.state
        guard state.qualityBits != nil, state.ldac == false else { return }
        controller.perform(.setLDAC(true, base: state.qualityBits ?? 0))
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: "Reconnect Earbuds", action: #selector(reconnect), keyEquivalent: "")
        menu.addItem(withTitle: "Hex Console…", action: #selector(openConsole), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "About EarFun Studio Control", action: #selector(showAbout), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.items.forEach { $0.target = self }
        menu.items.last?.target = NSApp
        return menu
    }

    @objc private func reconnect() {
        Task { await controller.connect() }
    }

    @objc private func openConsole() {
        console?.show()
    }

    @objc private func showAbout() {
        AboutPanel.show()
    }
}
