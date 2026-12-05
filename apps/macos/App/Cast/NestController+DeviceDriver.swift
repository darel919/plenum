// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2
import PlenumCore

extension NestController: DeviceDriver {
    var manifest: DeviceCapabilityManifest { NestProfile.manifest }

    /// A speaker is available once discovery finds it on the network.
    var isAvailable: Bool { !receivers.isEmpty }

    var switchLabel: String { "Speaker" }
}
