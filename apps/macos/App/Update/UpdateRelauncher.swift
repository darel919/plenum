// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Swaps the app bundle after Plenum quits, then reopens it. A running app cannot replace its own bundle, so a
/// small shell helper does the swap once this process has exited.
enum UpdateRelauncher {
    /// $1 is the process id to wait for, $2 the staged app, and $3 the installed app. If the new app cannot be
    /// moved in, the previous app is put back so the user is never left without one.
    private static let script = """
        while kill -0 "$1" 2>/dev/null; do sleep 0.2; done
        rm -rf "$3.previous"
        if mv "$3" "$3.previous"; then
            if mv "$2" "$3"; then
                rm -rf "$3.previous"
            else
                mv "$3.previous" "$3"
            fi
        fi
        open "$3"
        """

    static func launchAfterQuit(replacing installed: URL, with staged: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c", script, "plenum-update",
            String(ProcessInfo.processInfo.processIdentifier), staged.path, installed.path,
        ]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }
}
