// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// A device the app controls (PRD §2). The popover lists the available drivers and shows the
/// sections their manifests declare, so it does not need to know which devices exist.
@MainActor
public protocol DeviceDriver: AnyObject {
    var manifest: DeviceCapabilityManifest { get }
    /// Whether the device can be selected now.
    var isAvailable: Bool { get }
    /// The name shown on the device switcher.
    var switchLabel: String { get }
}
