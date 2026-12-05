// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// Settings applied when one of the profile's apps comes to the front. A nil field
/// means "leave that setting alone".
public struct ProfileActions: Codable, Equatable, Sendable {
    public var noise: NoiseMode?
    public var cancelMode: CancelMode?
    public var ambient: AmbientMode?
    public var gameMode: Bool?
    public var multipoint: Bool?
    public var hybridDeskMic: Bool?
    public var aggregateDevice: Bool?

    public init(
        noise: NoiseMode? = nil,
        cancelMode: CancelMode? = nil,
        ambient: AmbientMode? = nil,
        gameMode: Bool? = nil,
        multipoint: Bool? = nil,
        hybridDeskMic: Bool? = nil,
        aggregateDevice: Bool? = nil
    ) {
        self.noise = noise
        self.cancelMode = cancelMode
        self.ambient = ambient
        self.gameMode = gameMode
        self.multipoint = multipoint
        self.hybridDeskMic = hybridDeskMic
        self.aggregateDevice = aggregateDevice
    }
}

public struct AutomationProfile: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var bundleIdentifiers: [String]
    public var actions: ProfileActions

    public init(id: UUID = UUID(), name: String, bundleIdentifiers: [String], actions: ProfileActions) {
        self.id = id
        self.name = name
        self.bundleIdentifiers = bundleIdentifiers
        self.actions = actions
    }
}

public enum ProfileCatalog {
    /// Starting profiles from PRD section 4.4. The Cinema profile omits 3D Theater,
    /// because the EarFun app does not offer spatial audio on this model.
    public static let defaults: [AutomationProfile] = [
        AutomationProfile(
            id: UUID(uuidString: "6F1B2C10-0000-4000-8000-000000000001")!,
            name: "Cinema & Music",
            bundleIdentifiers: ["com.colliderli.iina", "com.apple.TV", "com.apple.Music"],
            actions: ProfileActions(noise: .anc, cancelMode: .adaptive, gameMode: false, aggregateDevice: true)
        ),
        AutomationProfile(
            id: UUID(uuidString: "6F1B2C10-0000-4000-8000-000000000002")!,
            name: "Gaming",
            bundleIdentifiers: ["net.kovidgoyal.kitty"],
            actions: ProfileActions(gameMode: true, hybridDeskMic: true)
        ),
        AutomationProfile(
            id: UUID(uuidString: "6F1B2C10-0000-4000-8000-000000000003")!,
            name: "Calls & Meetings",
            bundleIdentifiers: ["us.zoom.xos", "com.hnc.Discord", "com.apple.FaceTime"],
            actions: ProfileActions(noise: .ambient, ambient: .natural, hybridDeskMic: true)
        ),
        AutomationProfile(
            id: UUID(uuidString: "6F1B2C10-0000-4000-8000-000000000004")!,
            name: "Focus & Coding",
            bundleIdentifiers: ["dev.zed.Zed", "com.apple.Terminal", "com.microsoft.VSCode"],
            actions: ProfileActions(noise: .anc, cancelMode: .adaptive, multipoint: true)
        ),
    ]

    public static func profile(for bundleIdentifier: String, in profiles: [AutomationProfile]) -> AutomationProfile? {
        profiles.first { $0.bundleIdentifiers.contains(bundleIdentifier) }
    }
}
