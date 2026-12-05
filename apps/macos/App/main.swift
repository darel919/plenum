// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

if CommandLine.arguments.contains("--agent") {
    AgentMain.run()
}

if CommandLine.arguments.contains("--case-alert") {
    CaseAlert.run()
}

let application = NSApplication.shared
let menuBarOnly = CommandLine.arguments.contains("--menu-bar")
let delegate = AppDelegate(menuBarOnly: menuBarOnly)
application.delegate = delegate
application.setActivationPolicy(menuBarOnly ? .accessory : .regular)
application.run()
