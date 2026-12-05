// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Mac-side features that the panels and automation share.
@MainActor
final class HostFeatures {
    let voice = VoiceInputManager()
    let spatial = SpatialAggregateManager()
    let ldacDongle = LDACDongleWatcher()
    let profiles = ProfileStore()
    let automation: ContextAutomationManager

    init(controller: EarbudController) {
        automation = ContextAutomationManager(controller: controller, voice: voice, spatial: spatial, profileStore: profiles)
    }
}
