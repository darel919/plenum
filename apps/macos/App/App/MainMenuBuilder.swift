// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

/// The main menu. A regular app needs one, otherwise ⌘Q has no item to run. Its actions live on the app delegate,
/// so the menu and the window share one set of actions.
@MainActor
enum MainMenuBuilder {
    static func make(target: AppDelegate) -> NSMenu {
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
        appMenu.addItem(action("Reconnect Earbuds", #selector(AppDelegate.reconnectEarbuds), target))
        let loginAgent = action("Start Agent at Login", #selector(AppDelegate.toggleLoginAgent(_:)), target)
        loginAgent.state = LoginAgentItem.status == .enabled ? .on : .off
        appMenu.addItem(loginAgent)
        appMenu.addItem(action("Hex Console…", #selector(AppDelegate.openConsole), target))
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
