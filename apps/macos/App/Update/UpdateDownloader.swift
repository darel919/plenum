// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// Downloads a release archive into a new temporary folder. The archive is written to disk only after its
/// checksum matches the release's checksum file.
enum UpdateDownloader {
    static func download(_ release: Release) async throws -> URL {
        let archive = try await UpdateTransfer.data(for: URLRequest(url: release.archiveURL))
        let manifest = try await UpdateTransfer.data(for: URLRequest(url: release.checksumURL))
        try Checksum.verify(
            archive,
            against: String(decoding: manifest, as: UTF8.self),
            fileName: release.tag.archiveName
        )
        let folder = FileManager.default.temporaryDirectory.appending(
            path: "PlenumUpdate-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: release.tag.archiveName)
        try archive.write(to: file)
        return file
    }
}
