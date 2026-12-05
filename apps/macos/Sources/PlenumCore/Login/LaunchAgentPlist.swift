// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// The launchd job that runs the earbud agent at login. It is a plain LaunchAgent: launchd reads it straight from
/// `~/Library/LaunchAgents`. A ServiceManagement job is not used, because launchd rejects it once the app's
/// signature changes between builds.
public enum LaunchAgentPlist {
    public static let label = "com.darel919.plenum.agent"

    /// The arguments point at the app's own executable, so the agent runs the same build as the window.
    public static func document(executablePath: String) -> [String: Any] {
        [
            "Label": label,
            "ProgramArguments": [executablePath, "--agent"],
            "RunAtLoad": true,
        ]
    }

    public static func data(executablePath: String) throws -> Data {
        try PropertyListSerialization.data(
            fromPropertyList: document(executablePath: executablePath), format: .xml, options: 0)
    }
}
