// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Identity of the supported earbuds. Paired devices are matched by the Bluetooth address the user
/// chooses, because names can be changed.
public enum TW230Model {
    public static let displayName = "EarFun Air Pro 4i"
    public static let modelCode = "TW230"

    public static func matchesBluetoothAudioOutput(name: String) -> Bool {
        name.localizedCaseInsensitiveContains(displayName)
    }

    /// The earbuds advertise two SPP records. The first is on channel 5 and only returns RFCOMM credits. Channel 1
    /// answers the EF frames, so the connection must use this channel rather than the first SPP record.
    public static let serialChannelID: UInt8 = 1
}
