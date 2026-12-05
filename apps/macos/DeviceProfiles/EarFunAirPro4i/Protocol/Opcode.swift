// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Every command the TW230 client may send. This list is the allowlist: frames
/// with any other code are never written to the radio. Values are checked against
/// DeviceProfiles/EarFunAirPro4i/spec.json by EarFunAirPro4iTests.
public enum Opcode: UInt16, CaseIterable, Sendable, Codable {
    case firmwareRead = 0x1010
    case batteryRead = 0x1014
    case caseBatteryRead = 0x1018
    case audioModeRead = 0x1024
    case powerOffWrite = 0x2025
    case gameModeRead = 0x2030
    case gameModeWrite = 0x2035
    case findRead = 0x2050
    case findWrite = 0x2055
    case touchOffRead = 0x2060
    case touchOffWrite = 0x2065
    case touchGesturesRead = 0x2070
    case touchGesturesWrite = 0x2075
    case noiseModeRead = 0x2080
    case noiseModeWrite = 0x2085
    case equalizerWrite = 0x2095
    case qualityRead = 0x2100
    case qualityWrite = 0x2105
    case voicePromptVolumeRead = 0x2120
    case voicePromptVolumeWrite = 0x2125
    case autoOffRead = 0x2130
    case autoOffWrite = 0x2135
    case multipointRead = 0x2140
    case multipointWrite = 0x2145
    case ambientModeRead = 0x2300
    case ambientModeWrite = 0x2305
    case noiseCancelModeRead = 0x2310
    case noiseCancelModeWrite = 0x2315
    case volumeLimitRead = 0x2320
    case volumeLimitWrite = 0x2325

    public var isRead: Bool {
        switch self {
        case .firmwareRead, .batteryRead, .caseBatteryRead, .audioModeRead, .gameModeRead, .findRead,
            .touchOffRead, .touchGesturesRead, .noiseModeRead, .qualityRead, .voicePromptVolumeRead,
            .autoOffRead, .multipointRead, .ambientModeRead, .noiseCancelModeRead, .volumeLimitRead:
            true
        case .powerOffWrite, .gameModeWrite, .findWrite, .touchOffWrite, .touchGesturesWrite,
            .noiseModeWrite, .equalizerWrite, .qualityWrite, .voicePromptVolumeWrite, .autoOffWrite,
            .multipointWrite, .ambientModeWrite, .noiseCancelModeWrite, .volumeLimitWrite:
            false
        }
    }

    /// The read opcode whose reply carries the value this write changes.
    public var verifyingRead: Opcode? {
        switch self {
        case .gameModeWrite: .gameModeRead
        case .findWrite: .findRead
        case .touchOffWrite: .touchOffRead
        case .touchGesturesWrite: .touchGesturesRead
        case .noiseModeWrite: .noiseModeRead
        case .qualityWrite: .qualityRead
        case .voicePromptVolumeWrite: .voicePromptVolumeRead
        case .autoOffWrite: .autoOffRead
        case .multipointWrite: .multipointRead
        case .ambientModeWrite: .ambientModeRead
        case .noiseCancelModeWrite: .noiseCancelModeRead
        case .volumeLimitWrite: .volumeLimitRead
        default: nil
        }
    }
}
