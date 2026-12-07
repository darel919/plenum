// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// The EarFun earbuds. It owns the agent link, the Mac-side features and the diagnostics console.
@MainActor
final class EarbudModule: DeviceModule {
    private let controller = EarbudController()
    private lazy var host = HostFeatures(controller: controller)
    private lazy var console = HexConsoleWindowController(controller: controller)

    var menuActions: [DeviceMenuAction] {
        [
            DeviceMenuAction(title: "Reconnect Earbuds") { [controller] in
                Task { await controller.connect() }
            },
            DeviceMenuAction(title: "Hex Console…") { [weak self] in self?.console.show() },
        ]
    }

    func appDidLaunch(role: AppRole) {
        switch role {
        case .window:
            host.automation.startIfEnabled()
            controller.start()
            controller.setMenuBarVisible(true)
        case .menuBar:
            controller.start()
        }
    }

    func appWillTerminate() {
        controller.setMenuBarVisible(false)
    }

    func makePresentation() -> any DevicePresentation {
        EarbudModel(controller: controller, host: host, openConsole: { [weak self] in self?.console.show() })
    }
}
