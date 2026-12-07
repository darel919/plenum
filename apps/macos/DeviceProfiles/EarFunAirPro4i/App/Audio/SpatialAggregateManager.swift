// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import EarFunAirPro4i
import PlenumPlatform

/// Creates a CoreAudio aggregate device: the Mac's speakers keep the clock, and the earbuds
/// join with drift compensation. Whether macOS then applies spatial rendering is up to the
/// system; this is verified on hardware only.
@MainActor
final class SpatialAggregateManager {
    static let uid = "com.plenum.spatial"
    /// CoreAudio keeps the aggregate after the process that made it exits, so the system is the source of truth.
    var aggregate: AudioObjectID? {
        AudioDevices.all().first { AudioDevices.uid($0) == Self.uid }
    }

    var isActive: Bool { aggregate != nil }

    /// Returns an error message when the device could not be created or removed.
    func setActive(_ active: Bool) -> String? {
        if active, aggregate == nil {
            return create()
        }
        if !active, let aggregate {
            let status = AudioHardwareDestroyAggregateDevice(aggregate)
            guard status == noErr else { return "Could not remove the aggregate device (\(status))." }
        }
        return nil
    }

    private func create() -> String? {
        let outputs = AudioDevices.all().filter { AudioDevices.hasStreams($0, input: false) }
        guard
            let speakers = outputs.first(where: { AudioDevices.transportType($0) == kAudioDeviceTransportTypeBuiltIn }),
            let speakerUID = AudioDevices.uid(speakers),
            let earbuds = outputs.first(where: { EarbudChoice.isChosenAudioDevice(uid: AudioDevices.uid($0)) }),
            let earbudsUID = AudioDevices.uid(earbuds)
        else {
            return "Connect the earbuds and keep the Mac's speakers available first."
        }
        let description: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Plenum Spatial",
            kAudioAggregateDeviceUIDKey: Self.uid,
            kAudioAggregateDeviceMainSubDeviceKey: speakerUID,
            kAudioAggregateDeviceSubDeviceListKey: [
                [kAudioSubDeviceUIDKey: speakerUID],
                [kAudioSubDeviceUIDKey: earbudsUID, kAudioSubDeviceDriftCompensationKey: 1],
            ],
        ]
        var created = AudioObjectID(kAudioObjectUnknown)
        let status = AudioHardwareCreateAggregateDevice(description as CFDictionary, &created)
        guard status == noErr else { return "Could not create the aggregate device (\(status))." }
        return nil
    }
}
