// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import PlenumPlatform

/// The main menu. A regular app needs one, otherwise ⌘Q has no item to run. Its actions live on the app delegate,
/// so the menu and the window share one set of actions.
@MainActor
enum MainMenuBuilder {
    static func make(target: AppDelegate, deviceActions: [DeviceMenuAction]) -> NSMenu {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        menu.addItem(appItem)

        let appMenu = NSMenu(title: "Plenum")
        appMenu.addItem(action("About Plenum", #selector(AppDelegate.showAbout), target))
        appMenu.addItem(.separator())
        appMenu.addItem(action("Check for Updates…", #selector(AppDelegate.checkForUpdates), target))
        let launchCheck = action(
            "Check for Updates at Launch", #selector(AppDelegate.toggleLaunchCheck(_:)), target)
        launchCheck.state = target.updates.checksAtLaunch ? .on : .off
        appMenu.addItem(launchCheck)
        appMenu.addItem(.separator())
        let loginAgent = action("Start Agent at Login", #selector(AppDelegate.toggleLoginAgent(_:)), target)
        loginAgent.state = LoginAgentItem.isEnabled ? .on : .off
        appMenu.addItem(loginAgent)
        for deviceAction in deviceActions {
            appMenu.addItem(DeviceMenuItem(deviceAction))
        }
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "Quit Plenum", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        return menu
    }

    private static func action(_ title: String, _ selector: Selector, _ target: AnyObject) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = target
        return item
    }
}

/// A menu item that runs a device's action. The menu keeps the item, and the item keeps its action.
@MainActor
private final class DeviceMenuItem: NSMenuItem {
    private let deviceAction: DeviceMenuAction

    init(_ deviceAction: DeviceMenuAction) {
        self.deviceAction = deviceAction
        super.init(title: deviceAction.title, action: #selector(run), keyEquivalent: "")
        target = self
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func run() {
        deviceAction.run()
    }
}
