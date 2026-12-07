// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// The headless half of Plenum. It holds the earbud link and answers windows over a local socket. It never starts
/// AppKit, so it has no Dock icon, no menu bar item and no windows.
@MainActor
public enum AgentMain {
    /// Runs the agent until the process ends. `main.swift` calls this before AppKit starts, so it never returns.
    public static func run() -> Never {
        do {
            guard let lock = try AgentEndpoint.acquireLock() else { exit(0) }
            let controller = EarbudDeviceController()
            let audio = AgentAudio(controller: controller)
            let server = AgentServer(
                controller: controller, audio: audio, socketPath: try AgentEndpoint.socketPath())
            try server.start()
            let discovery = CaseDiscovery()
            let notifications = CaseNotifications(controller: controller)
            var notificationsReady = false
            discovery.hasChosenEarbuds = { EarbudChoice.addressKey != nil }
            discovery.onCandidate = { notifications.offer($0) }
            server.onConnectBluetooth = { notifications.connect() }
            server.onSetupBluetooth = { notifications.openBluetoothSettings() }
            notifications.start { allowed in
                notificationsReady = allowed
                if allowed && !controller.isConnected { discovery.start() }
            }
            var menuBar: Process?
            var menuBarEnabled = true
            var wasConnected = false
            let updateMenuBar = {
                if controller.isConnected && menuBarEnabled {
                    guard menuBar?.isRunning != true, let executable = Bundle.main.executableURL else { return }
                    let process = Process()
                    process.executableURL = executable
                    process.arguments = ["--menu-bar"]
                    do {
                        try process.run()
                        menuBar = process
                    } catch {
                        NSLog("Plenum could not start its menu bar: \(error)")
                    }
                } else if let process = menuBar {
                    if process.isRunning { process.terminate() }
                    menuBar = nil
                }
            }
            server.onMenuBarVisibility = { visible in
                menuBarEnabled = visible
                updateMenuBar()
            }
            let menuBarObserver = controller.addObserver {
                let connected = controller.isConnected
                if wasConnected && !connected { menuBarEnabled = true }
                if connected {
                    discovery.stop()
                    if !wasConnected { notifications.clearAlert() }
                } else if notificationsReady {
                    discovery.start()
                }
                wasConnected = connected
                updateMenuBar()
            }
            let watcher = EarbudPresenceWatcher(
                onConnected: { Task { await controller.connect() } },
                onDisconnected: { controller.disconnect() }
            )
            notifications.onSetup = {
                if PairedEarbudFinder.chosenEarbud() == nil { watcher.expectPairing() }
            }
            watcher.start()
            // The run loop keeps the IOBluetooth notifications and the socket sources alive.
            withExtendedLifetime((lock, server, watcher, menuBarObserver, discovery, notifications)) {
                RunLoop.main.run()
            }
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("Plenum agent failed: \(error)\n".utf8))
            exit(1)
        }
    }
}
