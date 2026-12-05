// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import EarFunCore

/// Creates a CoreAudio aggregate device: the Mac's speakers keep the clock, and the earbuds
/// join with drift compensation. Whether macOS then applies spatial rendering is up to the
/// system; this is verified on hardware only.
@MainActor
final class SpatialAggregateManager {
    static let uid = "com.earfun.studiocontrol.spatial"
    private(set) var aggregate: AudioObjectID?

    var isActive: Bool { aggregate != nil }

    /// Returns an error message when the device could not be created or removed.
    func setActive(_ active: Bool) -> String? {
        if active, aggregate == nil {
            return create()
        }
        if !active, let aggregate {
            let status = AudioHardwareDestroyAggregateDevice(aggregate)
            guard status == noErr else { return "Could not remove the aggregate device (\(status))." }
            self.aggregate = nil
        }
        return nil
    }

    private func create() -> String? {
        let outputs = AudioDevices.all().filter { AudioDevices.hasStreams($0, input: false) }
        guard let speakers = outputs.first(where: { AudioDevices.transportType($0) == kAudioDeviceTransportTypeBuiltIn }),
              let speakerUID = AudioDevices.uid(speakers),
              let earbuds = outputs.first(where: { AudioDevices.name($0) == TW230Model.bluetoothName }),
              let earbudsUID = AudioDevices.uid(earbuds)
        else {
            return "Connect the earbuds and keep the Mac's speakers available first."
        }
        let description: [String: Any] = [
            kAudioAggregateDeviceNameKey: "EarFun Studio Spatial",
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
        aggregate = created
        return nil
    }
}
