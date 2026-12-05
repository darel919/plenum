// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation
import IOBluetooth
import UserNotifications

@MainActor
final class CaseNotifications: NSObject, UNUserNotificationCenterDelegate {
    private static let connectAction = "CONNECT_EARBUDS"
    private static let setupAction = "OPEN_BLUETOOTH"
    private static let connectCategory = "EARBUDS_CONNECT"
    private static let setupCategory = "EARBUDS_SETUP"
    private let controller: EarbudDeviceController
    private let center = UNUserNotificationCenter.current()
    private var notificationsEnabled = false
    private var alertProcess: Process?
    private var connectionTimeout: Task<Void, Never>?
    var onSetup: (() -> Void)?

    init(controller: EarbudDeviceController) {
        self.controller = controller
        super.init()
    }

    func start(onReady: @escaping @MainActor (Bool) -> Void) {
        center.delegate = self
        let connect = UNNotificationAction(identifier: Self.connectAction, title: "Connect", options: [])
        let setup = UNNotificationAction(identifier: Self.setupAction, title: "Open Bluetooth Settings", options: [])
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.connectCategory, actions: [connect], intentIdentifiers: []),
            UNNotificationCategory(identifier: Self.setupCategory, actions: [setup], intentIdentifiers: []),
        ])
        Task {
            do {
                notificationsEnabled = try await center.requestAuthorization(options: [.alert, .sound])
                onReady(notificationsEnabled)
            } catch {
                NSLog("Plenum could not request notification access: \(error)")
                onReady(true)
            }
        }
    }

    func offer(_ candidate: CaseDetection.Candidate) {
        guard !controller.isConnected else { return }
        let paired = PairedEarbudFinder.chosenEarbud() != nil
        let content = UNMutableNotificationContent()
        switch candidate {
        case .supportedModel:
            content.title = "EarFun Air Pro 4i nearby"
            content.body = paired ? "Connect your earbuds?" : "Open Bluetooth Settings to pair your earbuds."
        case .unidentified:
            guard paired else { return }
            content.title = "Nearby earbuds may be yours"
            content.body = "A Fast Pair case may have opened. Connect your selected earbuds?"
        }
        guard notificationsEnabled else {
            showAlert(name: candidate == .supportedModel ? "known" : "nearby", paired: paired)
            return
        }
        content.categoryIdentifier = paired ? Self.connectCategory : Self.setupCategory
        let request = UNNotificationRequest(identifier: "earbud-case", content: content, trigger: nil)
        center.add(request)
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let action = response.actionIdentifier
        let category = response.notification.request.content.categoryIdentifier
        Task { @MainActor in
            if action == Self.connectAction
                || (action == UNNotificationDefaultActionIdentifier && category == Self.connectCategory)
            {
                self.connect()
            } else if action == Self.setupAction
                || (action == UNNotificationDefaultActionIdentifier && category == Self.setupCategory)
            {
                self.openBluetoothSettings()
            }
        }
        completionHandler()
    }

    func connect() {
        alertProcess = nil
        guard connectionTimeout == nil else { return }
        guard let device = PairedEarbudFinder.chosenEarbud() else {
            openBluetoothSettings()
            return
        }
        if device.isConnected() {
            Task { await controller.connect() }
        } else {
            let result = device.openConnection(self)
            guard result == kIOReturnSuccess else {
                connectionFailed(result)
                return
            }
            connectionTimeout = Task { [weak self] in
                do {
                    try await Task.sleep(for: .seconds(25))
                } catch {
                    return
                }
                guard let self else { return }
                connectionTimeout = nil
                if device.isConnected() {
                    await controller.connect()
                } else {
                    connectionFailed(kIOReturnTimeout)
                }
            }
        }
    }

    @objc func connectionComplete(_ device: IOBluetoothDevice, status: IOReturn) {
        connectionTimeout?.cancel()
        connectionTimeout = nil
        guard status == kIOReturnSuccess else {
            connectionFailed(status)
            return
        }
        Task { await controller.connect() }
    }

    private func connectionFailed(_ status: IOReturn) {
        NSLog("Plenum could not connect the earbuds: \(status)")
        guard notificationsEnabled else {
            showAlert(name: "failure", paired: false)
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "Could not connect the earbuds"
        content.body = "Make sure they are nearby, then check Bluetooth Settings."
        content.categoryIdentifier = Self.setupCategory
        center.add(UNNotificationRequest(identifier: "earbud-case", content: content, trigger: nil))
    }

    func openBluetoothSettings() {
        onSetup?()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["x-apple.systempreferences:com.apple.BluetoothSettings"]
        do {
            try process.run()
        } catch {
            NSLog("Plenum could not open Bluetooth Settings: \(error)")
        }
    }

    private func showAlert(name: String, paired: Bool) {
        guard alertProcess?.isRunning != true else { return }
        guard let executable = Bundle.main.executableURL else { return }
        let process = Process()
        process.executableURL = executable
        process.arguments = ["--case-alert", name, paired ? "connect" : "setup"]
        do {
            try process.run()
            alertProcess = process
        } catch {
            NSLog("Plenum could not show the earbud alert: \(error)")
        }
    }

    func clearAlert() {
        center.removeDeliveredNotifications(withIdentifiers: ["earbud-case"])
        if let process = alertProcess, process.isRunning { process.terminate() }
        alertProcess = nil
    }
}
