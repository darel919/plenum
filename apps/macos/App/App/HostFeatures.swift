// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Mac-side features the window shows. The hybrid desk mic, smart call switching and LDAC run in the agent, so
/// the window reads and sets them through `EarbudController`.
@MainActor
final class HostFeatures {
    /// Only reads the earbuds' input rate for the status line. The hybrid state lives in the agent.
    let voice = VoiceInputManager()
    let spatial = SpatialAggregateManager()
    let profiles = ProfileStore()
    let automation: ContextAutomationManager

    init(controller: EarbudController) {
        automation = ContextAutomationManager(controller: controller, spatial: spatial, profileStore: profiles)
    }
}
