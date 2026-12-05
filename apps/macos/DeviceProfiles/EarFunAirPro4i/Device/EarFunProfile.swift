// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The EarFun Air Pro 4i (TW230) manifest. Mirrors its entry in DeviceProfiles/<device>/manifest.json;
/// EarFunAirPro4iTests fails if the two differ.
public enum EarFunProfile {
    public static let fastPairModelID: [UInt8] = [0xa7, 0xb5, 0x4e]
    public static let manifest = DeviceCapabilityManifest(
        identity: .init(
            deviceID: "earfun-air-pro-4i", displayName: "EarFun Air Pro 4i",
            modelCode: "TW230", transportType: .bluetoothDual
        ),
        telemetrySchema: .init(metrics: [.leftBattery, .rightBattery, .caseBattery, .activeCodec]),
        controlModules: .init(
            noiseControlModes: ["off", "ambient", "anc"], eqBands: 10,
            dspToggles: ["gameMode", "ldac", "multipoint"], gestureSlots: 8, castRoutingOptions: []
        ),
        audioPipeline: .init(
            nativeCodecs: ["AAC", "SBC", "LDAC"], supports51AggregateHRTF: true,
            supportsWidebandMSBC: false, supportsLosslessCastFLAC: false
        ),
        quirks: [.ldacDisablesMultipoint, .macOsBlocksNativeLdac, .hfpDropsToMono]
    )
}
