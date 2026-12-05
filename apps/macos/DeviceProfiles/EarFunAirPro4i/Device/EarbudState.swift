// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Everything the client knows about the earbuds. A field is nil until the
/// device has answered a read for it. Values come only from device replies or
/// from a write the client has just sent and is verifying.
public struct EarbudState: Equatable, Sendable, Codable {
    public var firmware: String?
    public var batteryLeft: Int?
    public var batteryRight: Int?
    public var caseBattery: Int?
    public var codec: AudioCodec?
    public var noise: NoiseMode?
    public var cancelMode: CancelMode?
    public var ambient: AmbientMode?
    public var gameMode: Bool?
    public var multipoint: Bool?
    public var qualityBits: UInt8?
    public var voicePrompt: VoicePromptVolume?
    public var autoOff: AutoOffTimer?
    public var volumeLimit: VolumeLimit?
    public var ringing: Set<Earbud>?
    public var touchOff: Set<Earbud>?
    public var touchMap: TouchMap?

    public init() {}

    public var ldac: Bool? {
        qualityBits.map { $0 & Self.ldacBit != 0 }
    }

    public static let ldacBit: UInt8 = 4
}
