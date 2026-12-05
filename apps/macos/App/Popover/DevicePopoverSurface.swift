// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import PlenumCore

/// The popover content one device contributes. The popover shows the sections the selected
/// device's manifest declares, so adding a device means adding a driver and a surface, not
/// editing the popover.
@MainActor
protocol DevicePopoverSurface: AnyObject {
    var device: any DeviceDriver { get }
    var isCurrentAudioOutput: Bool { get }
    var hasActiveSession: Bool { get }
    /// Each view with the section it shows. The popover hides sections the selected device does not declare.
    var sections: [(section: HUDSection, view: NSView)] { get }
    /// Views shown only while this device is selected, such as a connect button.
    var selectedOnlyViews: [NSView] { get }
    func isSectionAvailable(_ section: HUDSection) -> Bool
    /// `onChange` runs after the device's state changes. `onLayoutChange` runs after a section changes height.
    func bind(onChange: @escaping () -> Void, onLayoutChange: @escaping () -> Void)
    /// Removes the callback that `bind` registered with the device.
    func unbind()
    /// Renders the device's state into the surface's views.
    func refresh()
}
