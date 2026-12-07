// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// The Google Nest Mini speaker. Discovery runs only while the window is open.
@MainActor
final class SpeakerModule: DeviceModule {
    private let nest = NestController()

    func windowDidOpen() {
        nest.startDiscovery()
    }

    func windowDidClose() {
        nest.stopDiscovery()
    }

    func makePresentation() -> any DevicePresentation {
        SpeakerModel(nest: nest)
    }
}
