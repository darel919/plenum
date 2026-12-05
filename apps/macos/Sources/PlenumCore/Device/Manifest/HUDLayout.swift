// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// The popover sections a device can show. A device gets a section only when its manifest
/// declares the capability it needs, so no control appears for hardware that lacks it.
public enum HUDSection: CaseIterable, Sendable {
    case battery
    case noise
    case bento
    case equalizer
    case touch
    case device
    case speakerVolume
}

public enum HUDLayout {
    /// The sections to show for a device. A section is listed only when this build implements it,
    /// so a declared capability with no UI yet (the Nest's bass and treble, for example) shows nothing.
    public static func sections(for manifest: DeviceCapabilityManifest) -> Set<HUDSection> {
        switch manifest.identity.transportType {
        case .bluetoothDual:
            return earbudSections(manifest)
        case .googleCast, .castStereoPair:
            return [.speakerVolume]
        }
    }

    private static func earbudSections(_ manifest: DeviceCapabilityManifest) -> Set<HUDSection> {
        var sections: Set<HUDSection> = [.device]
        if manifest.telemetrySchema.metrics.contains(.leftBattery) { sections.insert(.battery) }
        if !manifest.controlModules.noiseControlModes.isEmpty { sections.insert(.noise) }
        if !manifest.controlModules.dspToggles.isEmpty { sections.insert(.bento) }
        if manifest.controlModules.eqBands > 0 { sections.insert(.equalizer) }
        if manifest.controlModules.gestureSlots > 0 { sections.insert(.touch) }
        return sections
    }
}
