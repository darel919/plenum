// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Testing

@testable import PlenumCore

struct BluetoothAddressTests {
    @Test func matchesTheIOBluetoothFormAndTheCoreAudioUID() {
        let fromBluetooth = BluetoothAddress.key("70-5a-6f-6b-e1-c0")
        #expect(fromBluetooth != nil)
        #expect(fromBluetooth == BluetoothAddress.key("70-5A-6F-6B-E1-C0:input"))
        #expect(fromBluetooth == BluetoothAddress.key("70-5A-6F-6B-E1-C0:output"))
    }

    @Test func keepsDifferentDevicesApart() {
        #expect(BluetoothAddress.key("70-5a-6f-6b-e1-c0") != BluetoothAddress.key("2c-32-6a-ec-df-9b"))
    }

    @Test func rejectsUIDsThatAreNotAddresses() {
        #expect(BluetoothAddress.key("7145D3E7-070D-4D67-B957-928200000003") == nil)
    }

    @Test func rejectsShortOrEmptyText() {
        #expect(BluetoothAddress.key("70-5a-6f") == nil)
        #expect(BluetoothAddress.key("") == nil)
    }
}
