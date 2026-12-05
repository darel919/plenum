// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Identity of the supported earbuds. The Bluetooth name is how paired devices are matched,
/// as external protocol reference does; the service UUID is the classic serial port profile (SPP).
public enum TW230Model {
    public static let displayName = "EarFun Air Pro 4i"
    public static let modelCode = "TW230"
    public static let bluetoothName = "EarFun Air Pro 4i"
    public static let sppServiceClassID: UInt16 = 0x1101
}
