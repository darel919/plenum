// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunCore

/// When a profile's app comes to the front, applies that profile's earbud and host settings.
@MainActor
final class ContextAutomationManager {
    static let enabledKey = "context-automation-enabled"

    private(set) var isEnabled: Bool
    private(set) var activeProfileName: String?
    private let controller: EarbudController
    private let voice: VoiceInputManager
    private let spatial: SpatialAggregateManager
    private let profileStore: ProfileStore
    private var observer: NSObjectProtocol?

    init(
        controller: EarbudController,
        voice: VoiceInputManager,
        spatial: SpatialAggregateManager,
        profileStore: ProfileStore = ProfileStore(),
        defaults: UserDefaults = .standard
    ) {
        self.controller = controller
        self.voice = voice
        self.spatial = spatial
        self.profileStore = profileStore
        isEnabled = defaults.bool(forKey: Self.enabledKey)
    }

    var profiles: [AutomationProfile] { profileStore.profiles }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
        if enabled {
            startObserving()
            frontmostChanged(NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
        } else {
            stopObserving()
            activeProfileName = nil
        }
    }

    func startIfEnabled() {
        if isEnabled { setEnabled(true) }
    }

    private func startObserving() {
        guard observer == nil else { return }
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let bundleID = (note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication)?.bundleIdentifier
            Task { @MainActor in self?.frontmostChanged(bundleID) }
        }
    }

    private func stopObserving() {
        if let observer {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
        observer = nil
    }

    private func frontmostChanged(_ bundleID: String?) {
        guard isEnabled, let bundleID, let profile = ProfileCatalog.profile(for: bundleID, in: profiles) else { return }
        guard profile.name != activeProfileName else { return }
        activeProfileName = profile.name
        apply(profile.actions)
    }

    private func apply(_ actions: ProfileActions) {
        var commands: [EarbudCommand] = []
        if let noise = actions.noise { commands.append(.setNoise(noise)) }
        if let cancel = actions.cancelMode { commands.append(.setCancelMode(cancel)) }
        if let ambient = actions.ambient { commands.append(.setAmbient(ambient)) }
        if let game = actions.gameMode { commands.append(.setGameMode(game)) }
        if let multipoint = actions.multipoint { commands.append(.setMultipoint(multipoint)) }
        if let hybrid = actions.hybridDeskMic { _ = voice.setHybridDeskMic(hybrid) }
        if let aggregate = actions.aggregateDevice { _ = spatial.setActive(aggregate) }
        if !commands.isEmpty {
            Task { await controller.run(commands) }
        }
    }
}
