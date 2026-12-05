// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

enum AgentLaunchError: Error {
    case noExecutable
    case unreachable
}

/// Connects a window to the agent. When no agent is running, the window starts one from its own executable.
enum AgentLauncher {
    private static let attempts = 50
    private static let retryDelay = Duration.milliseconds(100)

    /// Returns a connected socket. A freshly started agent gets about five seconds to start listening.
    static func connect() async throws -> Int32 {
        let path = try AgentEndpoint.socketPath()
        if let fd = try? AgentSocket.connect(to: path) { return fd }
        try startAgent()
        for _ in 0..<attempts {
            try await Task.sleep(for: retryDelay)
            if let fd = try? AgentSocket.connect(to: path) { return fd }
        }
        throw AgentLaunchError.unreachable
    }

    /// The agent is a separate process, so it outlives this window. A second agent exits on the lock.
    private static func startAgent() throws {
        guard let executable = Bundle.main.executableURL else { throw AgentLaunchError.noExecutable }
        let process = Process()
        process.executableURL = executable
        process.arguments = ["--agent"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }
}
