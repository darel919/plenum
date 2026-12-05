// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// EarFun's BLE manufacturer identifier (PRD §2). Bluetooth sends company IDs little-endian,
/// so the payload starts with 0x70 0x5A. The advertisement body is not decoded: its layout
/// is not documented, so battery values from adverts are not shown.
public enum EarFunAdvertisement {
    public static let companyID: UInt16 = 0x5A70

    public static func companyIdentifier(of manufacturerData: [UInt8]) -> UInt16? {
        guard manufacturerData.count >= 2 else { return nil }
        return UInt16(manufacturerData[0]) | UInt16(manufacturerData[1]) << 8
    }

    public static func isEarFun(_ manufacturerData: [UInt8]) -> Bool {
        companyIdentifier(of: manufacturerData) == companyID
    }
}
