// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// A published release and the two assets the updater downloads: the app archive and its SHA-256 file.
public struct Release: Equatable, Sendable {
    public let tag: ReleaseTag
    public let archiveURL: URL
    public let checksumURL: URL

    public init(tag: ReleaseTag, archiveURL: URL, checksumURL: URL) {
        self.tag = tag
        self.archiveURL = archiveURL
        self.checksumURL = checksumURL
    }
}
