// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import PlenumCore

struct DeviceChoiceTests {
    @Test func keepsTheUsersChoiceWhileItIsAvailable() {
        #expect(DeviceChoice.resolve(preferred: "speaker", available: ["earbuds", "speaker"]) == "speaker")
    }

    @Test func fallsBackToTheFirstAvailableDeviceWhenTheChoiceDisappears() {
        #expect(DeviceChoice.resolve(preferred: "speaker", available: ["earbuds"]) == "earbuds")
    }

    @Test func picksTheFirstAvailableDeviceWithoutAChoice() {
        #expect(DeviceChoice.resolve(preferred: nil, available: ["earbuds", "speaker"]) == "earbuds")
    }

    @Test func selectsNothingWhenNoDeviceIsAvailable() {
        #expect(DeviceChoice.resolve(preferred: "speaker", available: []) == nil)
    }
}
