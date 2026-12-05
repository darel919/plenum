// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumCore

extension EarbudController: DeviceDriver {
    var manifest: DeviceCapabilityManifest { EarFunProfile.manifest }

    /// The earbuds stay on the switcher while disconnected, so the user can reconnect from the popover.
    var isAvailable: Bool { true }

    var switchLabel: String { "EarFun" }
}
