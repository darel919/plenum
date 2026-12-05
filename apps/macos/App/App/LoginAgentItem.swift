// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

enum LoginAgentError: Error {
    case noExecutable
    case launchctlFailed(command: String, status: Int32)
}

/// Runs the earbud agent at login. The earbud link lives in the agent, so it must be up when the window is closed.
/// Plenum writes the launchd job to `~/Library/LaunchAgents` and loads it with launchctl. The job is not registered
/// through ServiceManagement, because launchd rejects those jobs when the app's signature changes between builds.
enum LoginAgentItem {
    private static let label = LaunchAgentPlist.label

    private static var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appending(path: "Library/LaunchAgents/\(label).plist")
    }

    private static var domain: String { "gui/\(getuid())" }

    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try install()
        } else {
            uninstall()
        }
    }

    private static func install() throws {
        guard let executable = Bundle.main.executableURL else { throw LoginAgentError.noExecutable }
        let directory = plistURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try LaunchAgentPlist.data(executablePath: executable.path)
        try data.write(to: plistURL, options: .atomic)
        // A job loaded from an older plist keeps its old arguments, so unload it before loading the new one.
        try? runLaunchctl(["bootout", "\(domain)/\(label)"])
        try runLaunchctl(["bootstrap", domain, plistURL.path])
    }

    private static func uninstall() {
        try? runLaunchctl(["bootout", "\(domain)/\(label)"])
        try? FileManager.default.removeItem(at: plistURL)
    }

    private static func runLaunchctl(_ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw LoginAgentError.launchctlFailed(command: arguments[0], status: process.terminationStatus)
        }
    }
}
