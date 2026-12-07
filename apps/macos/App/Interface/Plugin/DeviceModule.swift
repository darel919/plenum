// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import SwiftUI

enum AppRole {
    case window
    case menuBar
}

/// An item a device adds to the app menu, such as a diagnostics console.
struct DeviceMenuAction {
    let title: String
    let run: @MainActor () -> Void
}

/// One supported device as the app sees it. A module lives as long as the process, owns the device's link and
/// services, and hands the interface a fresh `DevicePresentation` each time a window or popover opens. The
/// interface knows only these two protocols, so supporting a device means adding a module to `DeviceCatalog`.
@MainActor
protocol DeviceModule: AnyObject {
    var menuActions: [DeviceMenuAction] { get }
    func appDidLaunch(role: AppRole)
    func appWillTerminate()
    /// Runs while the main window is open, for work such as speaker discovery that must not run while idle.
    func windowDidOpen()
    func windowDidClose()
    func makePresentation() -> any DevicePresentation
}

extension DeviceModule {
    var menuActions: [DeviceMenuAction] { [] }
    func appDidLaunch(role: AppRole) {}
    func appWillTerminate() {}
    func windowDidOpen() {}
    func windowDidClose() {}
}

/// What the window and popover read from one device while they are open. Conforming types are observable, so
/// every property below registers with SwiftUI when a view reads it.
@MainActor
protocol DevicePresentation: AnyObject {
    var deviceID: String { get }
    var displayName: String { get }
    /// The label on the popover's device switcher.
    var shortName: String { get }
    var symbol: String { get }
    /// The line under the name in the sidebar.
    var subtitle: String { get }
    /// Whether the device is listed now. An unlisted device cannot be selected.
    var isAvailable: Bool { get }
    var isCurrentAudioOutput: Bool { get }
    var hasActiveSession: Bool { get }
    /// Starts observing the device. `unbind` releases it, so a closed window holds no device callbacks.
    func bind()
    func unbind()
    func makeDetailView() -> AnyView
    func makeQuickControlsView() -> AnyView
}
