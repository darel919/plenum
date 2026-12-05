// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// A release name such as `v0.1.0-20261205-77hsgyuq`: the app version, the build date, and the first eight hex
/// digits of the commit. The commit is the part that decides whether two builds are the same.
public struct ReleaseTag: Equatable, Sendable, CustomStringConvertible {
    public let version: String
    public let buildDate: String
    public let commit: String

    public init?(_ text: String) {
        guard let match = text.wholeMatch(of: /v([0-9]+\.[0-9]+\.[0-9]+)-([0-9]{8})-([0-9a-f]{8})/) else {
            return nil
        }
        version = String(match.1)
        buildDate = String(match.2)
        commit = String(match.3)
    }

    public var description: String {
        "v\(version)-\(buildDate)-\(commit)"
    }

    /// The app archive the release script writes, and the checksum file that goes with it.
    public var archiveName: String {
        "Plenum-\(self).zip"
    }

    public var checksumName: String {
        "\(archiveName).sha256"
    }
}
