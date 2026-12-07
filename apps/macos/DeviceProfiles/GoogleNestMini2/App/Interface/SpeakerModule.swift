// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumPlatform

/// The Google Nest Mini speaker. Discovery runs only while the window is open.
@MainActor
public final class SpeakerModule: DeviceModule {
    private let nest = NestController()

    public init() {}

    public func windowDidOpen() {
        nest.startDiscovery()
    }

    public func windowDidClose() {
        nest.stopDiscovery()
    }

    public func makePresentation() -> any DevicePresentation {
        SpeakerModel(nest: nest)
    }
}
