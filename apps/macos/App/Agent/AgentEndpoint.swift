// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Darwin
import Foundation

/// Where the agent keeps its socket and lock: Application Support/Plenum, readable only by the user.
enum AgentEndpoint {
    static func socketPath() throws -> String {
        try directory().appending(path: "agent.sock").path
    }

    /// Holds an exclusive lock for the agent's lifetime, so a second agent exits instead of replacing the first.
    /// The kernel releases the lock when the process exits, even after a crash, so no stale lock remains.
    static func acquireLock() throws -> Int32? {
        let fd = open(try directory().appending(path: "agent.lock").path, O_CREAT | O_RDWR, 0o600)
        guard fd >= 0 else { return nil }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            Darwin.close(fd)
            return nil
        }
        return fd
    }

    private static func directory() throws -> URL {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let url = support.appending(path: "Plenum", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(
            at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return url
    }
}
