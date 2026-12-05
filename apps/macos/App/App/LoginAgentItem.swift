// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import ServiceManagement

/// Runs the earbud agent at login. The earbud link lives in the agent, so it must be up when the window is closed.
/// launchd starts the agent from the plist in the bundle's `Contents/Library/LaunchAgents`. macOS lists the entry
/// under Login Items, and it may ask the user to approve it there.
enum LoginAgentItem {
    static let plistName = "com.darel919.plenum.agent.plist"

    private static var service: SMAppService { .agent(plistName: plistName) }

    static var status: SMAppService.Status { service.status }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try service.register()
        } else {
            try service.unregister()
        }
    }
}
