// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Identifies a Bluetooth device by its address. The address does not change when the user renames
/// the device, so it can tell devices apart where a name cannot.
public enum BluetoothAddress {
    /// The 12 hex digits of an address, upper case. Accepts the form IOBluetooth reports ("70-5a-6f-6b-e1-c0")
    /// and the form that starts a CoreAudio UID for a Bluetooth device ("70-5A-6F-6B-E1-C0:output").
    /// Returns nil for any other text, such as a UID that is a plain UUID.
    public static func key(_ text: String) -> String? {
        let address = text.split(separator: ":", maxSplits: 1).first.map(String.init) ?? ""
        let digits = address.filter { $0 != "-" }.uppercased()
        guard digits.count == 12, digits.allSatisfy(\.isHexDigit) else { return nil }
        return digits
    }
}
