// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// The headless half of Plenum. It holds the earbud link and answers windows over a local socket. It never starts
/// AppKit, so it has no Dock icon, no menu bar item and no windows.
@MainActor
enum AgentMain {
    /// Runs the agent until the process ends. `main.swift` calls this before AppKit starts, so it never returns.
    static func run() -> Never {
        do {
            guard let lock = try AgentEndpoint.acquireLock() else { exit(0) }
            let controller = EarbudDeviceController()
            let audio = AgentAudio(controller: controller)
            let server = AgentServer(
                controller: controller, audio: audio, socketPath: try AgentEndpoint.socketPath())
            try server.start()
            let watcher = EarbudPresenceWatcher(
                onConnected: { Task { await controller.connect() } },
                onDisconnected: { controller.disconnect() }
            )
            watcher.start()
            // The run loop keeps the IOBluetooth notifications and the socket sources alive.
            withExtendedLifetime((lock, server, watcher)) {
                RunLoop.main.run()
            }
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("Plenum agent failed: \(error)\n".utf8))
            exit(1)
        }
    }
}
