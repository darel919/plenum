// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumPlatform

/// The EarFun earbuds. It owns the agent link, the Mac-side features and the diagnostics console.
@MainActor
public final class EarbudModule: DeviceModule {
    private let controller = EarbudController()
    private lazy var host = HostFeatures(controller: controller)
    private lazy var console = HexConsoleWindowController(controller: controller)

    public init() {}

    public var menuActions: [DeviceMenuAction] {
        [
            DeviceMenuAction(title: "Reconnect Earbuds") { [controller] in
                Task { await controller.connect() }
            },
            DeviceMenuAction(title: "Hex Console…") { [weak self] in self?.console.show() },
        ]
    }

    public func appDidLaunch(role: AppRole) {
        switch role {
        case .window:
            host.automation.startIfEnabled()
            controller.start()
            controller.setMenuBarVisible(true)
        case .menuBar:
            controller.start()
        }
    }

    public func appWillTerminate() {
        controller.setMenuBarVisible(false)
    }

    public func makePresentation() -> any DevicePresentation {
        EarbudModel(controller: controller, host: host, openConsole: { [weak self] in self?.console.show() })
    }
}
