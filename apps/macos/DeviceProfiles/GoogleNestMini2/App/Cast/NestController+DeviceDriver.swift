// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2
import PlenumCore

extension NestController: DeviceDriver {
    var manifest: DeviceCapabilityManifest { NestProfile.manifest }

    var isAvailable: Bool { !receivers.isEmpty || isBluetoothOutput }

    var switchLabel: String {
        String(NestProfile.manifest.identity.modelCode.split(separator: " ").suffix(2).joined(separator: " "))
    }
}
