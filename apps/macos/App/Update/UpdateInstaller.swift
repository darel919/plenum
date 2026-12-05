// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// Unpacks a verified archive and checks that it is the exact release that was downloaded, before anything replaces
/// the running app.
enum UpdateInstaller {
    /// Returns the path of the unpacked Plenum.app, ready to swap in.
    static func stage(archive: URL, expected: Release) async throws -> URL {
        let folder = archive.deletingLastPathComponent().appending(path: "unpacked", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let unpacked = try await runTool("/usr/bin/ditto", ["-x", "-k", archive.path, folder.path])
        guard unpacked == 0 else { throw UpdateError.unpackFailed }

        let app = folder.appending(path: "Plenum.app", directoryHint: .isDirectory)
        let info = NSDictionary(contentsOf: app.appending(path: "Contents/Info.plist")) as? [String: Any]
        try UpdateCheck.validatePackage(infoDictionary: info ?? [:], expected: expected)

        let signature = try await runTool("/usr/bin/codesign", ["--verify", "--strict", app.path])
        guard signature == 0 else { throw UpdateError.signatureInvalid }
        return app
    }

    /// Runs a system tool off the main thread and returns its exit status.
    private static func runTool(_ path: String, _ arguments: [String]) async throws -> Int32 {
        try await Task.detached {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = arguments
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        }.value
    }
}
