// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import PlenumCore

/// The speaker part of the popover. It renders `NestController` state through `NestPanel` and
/// forwards the panel's actions to the controller.
@MainActor
final class NestPopoverSurface: DevicePopoverSurface {
    let device: any DeviceDriver

    var isCurrentAudioOutput: Bool { nest.isBluetoothOutput }

    var hasActiveSession: Bool { nest.isConnected }

    private let nest: NestController
    private let panel = NestPanel()
    private var observerToken: ChangeObservers.Token?

    var sections: [(section: HUDSection, view: NSView)] { [(section: .speakerVolume, view: panel)] }

    var selectedOnlyViews: [NSView] { [] }

    func isSectionAvailable(_ section: HUDSection) -> Bool { true }

    init(nest: NestController) {
        self.nest = nest
        device = nest
        panel.onSelectReceiver = { receiver in
            Task { await nest.connect(to: receiver) }
        }
        panel.onVolume = { level in nest.setVolume(level) }
        panel.onMute = { muted in nest.setMuted(muted) }
        panel.onMacAudio = { on in
            Task { await nest.setMacAudioPlayback(on) }
        }
    }

    /// A speaker panel has no disclosure rows, so it never changes height on its own.
    func bind(onChange: @escaping () -> Void, onLayoutChange _: @escaping () -> Void) {
        observerToken = nest.addObserver(onChange)
    }

    func unbind() {
        guard let token = observerToken else { return }
        nest.removeObserver(token)
        observerToken = nil
    }

    func refresh() {
        panel.apply(nest)
    }
}
