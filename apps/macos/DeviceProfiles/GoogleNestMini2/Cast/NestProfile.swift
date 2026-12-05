// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The Google Nest Mini (2nd Gen) manifest. Mirrors its entry in DeviceProfiles/<device>/manifest.json;
/// GoogleNestMini2Tests fails if the two differ.
public enum NestProfile {
    public static let manifest = DeviceCapabilityManifest(
        identity: .init(
            deviceID: "google-nest-mini-2", displayName: "Google Nest Mini (2nd Gen)",
            modelCode: "Google Nest Mini", transportType: .googleCast
        ),
        telemetrySchema: .init(metrics: [.wifiSignalDbm, .sampleRateHz]),
        controlModules: .init(
            noiseControlModes: [], eqBands: 2, dspToggles: ["bassTrebleEQ"],
            gestureSlots: 0, castRoutingOptions: ["castLossless", "airPlayBridge", "btOut"]
        ),
        audioPipeline: .init(
            nativeCodecs: [], supports51AggregateHRTF: false,
            supportsWidebandMSBC: false, supportsLosslessCastFLAC: true
        ),
        quirks: [.noNativeMacOsCastAudio, .gen2OnlyStereoPairing]
    )

    public static func matchesBluetoothAudioOutput(name: String) -> Bool {
        let modelFamily = manifest.identity.modelCode.split(separator: " ").suffix(2).joined(separator: " ")
        return !modelFamily.isEmpty && name.localizedCaseInsensitiveContains(modelFamily)
    }
}
