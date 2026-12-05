// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// The build this app was made as, read from its Info.plist. The release script writes these keys.
public struct AppBuild: Equatable, Sendable {
    public static let bundleIdentifier = "com.plenum.app"

    public let tag: ReleaseTag

    /// Returns nil when the bundle was not made by the release script, such as a `swift run` build.
    public init?(infoDictionary info: [String: Any]) {
        guard
            let version = info["CFBundleShortVersionString"] as? String,
            let buildDate = info["CFBundleVersion"] as? String,
            let commit = info["PlenumCommit"] as? String,
            let tag = ReleaseTag("v\(version)-\(buildDate)-\(commit)")
        else {
            return nil
        }
        self.tag = tag
    }
}
