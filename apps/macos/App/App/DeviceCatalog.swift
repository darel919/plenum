// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// The one place that names the supported devices. Everything else reaches a device through `DeviceModule`, so
/// adding a device means writing its module and adding it to this list.
@MainActor
final class DeviceCatalog {
    private let modules: [any DeviceModule] = [
        EarbudModule(),
        SpeakerModule(),
    ]

    var menuActions: [DeviceMenuAction] { modules.flatMap(\.menuActions) }

    func makeDirectory() -> DeviceDirectory {
        DeviceDirectory(presentations: modules.map { $0.makePresentation() })
    }

    func appDidLaunch(role: AppRole) {
        for module in modules {
            module.appDidLaunch(role: role)
        }
    }

    func appWillTerminate() {
        for module in modules {
            module.appWillTerminate()
        }
    }

    func windowDidOpen() {
        for module in modules {
            module.windowDidOpen()
        }
    }

    func windowDidClose() {
        for module in modules {
            module.windowDidClose()
        }
    }
}
