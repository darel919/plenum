// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// A Cast receiver as advertised on `_googlecast._tcp.local` (PRD §4.1). Only `id`, `fn` and `md`
/// are required; the advertisement's `ca` capability bitmask is kept raw because its bit meanings
/// are not verified against the Nest Mini 2 yet.
public struct CastDeviceIdentity: Equatable, Sendable {
    public let uuid: String
    public let friendlyName: String
    public let model: String
    public let capabilityBits: Int

    public init(uuid: String, friendlyName: String, model: String, capabilityBits: Int) {
        self.uuid = uuid
        self.friendlyName = friendlyName
        self.model = model
        self.capabilityBits = capabilityBits
    }

    /// Returns nil when the record lacks the fields needed to name and address the device.
    public static func parse(txt: [String: String]) -> CastDeviceIdentity? {
        guard let uuid = nonEmpty(txt["id"]),
            let friendlyName = nonEmpty(txt["fn"]),
            let model = nonEmpty(txt["md"])
        else { return nil }
        let bits = Int(txt["ca"] ?? "") ?? 0
        return CastDeviceIdentity(uuid: uuid, friendlyName: friendlyName, model: model, capabilityBits: bits)
    }

    /// The profile for this model, or nil when the model is not one this app supports.
    public var manifest: DeviceCapabilityManifest? {
        model == NestProfile.manifest.identity.modelCode ? NestProfile.manifest : nil
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }
}
