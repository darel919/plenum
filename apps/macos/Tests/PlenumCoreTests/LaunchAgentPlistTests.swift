// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore
import Testing

struct LaunchAgentPlistTests {
    private func decoded(executablePath: String) throws -> [String: Any] {
        let data = try LaunchAgentPlist.data(executablePath: executablePath)
        let object = try PropertyListSerialization.propertyList(from: data, format: nil)
        return try #require(object as? [String: Any])
    }

    @Test func runsTheAgentFromTheExecutableAtLoad() throws {
        let path = "/Applications/Plenum.app/Contents/MacOS/Plenum"
        let plist = try decoded(executablePath: path)

        #expect(plist["Label"] as? String == LaunchAgentPlist.label)
        #expect(plist["ProgramArguments"] as? [String] == [path, "--agent"])
        #expect(plist["RunAtLoad"] as? Bool == true)
    }

    /// launchd takes ProgramArguments as an array, so a path with spaces must stay one argument.
    @Test func keepsAPathWithSpacesAsOneArgument() throws {
        let path = "/Users/Jane Doe/Apps/Plenum.app/Contents/MacOS/Plenum"
        let plist = try decoded(executablePath: path)

        #expect(plist["ProgramArguments"] as? [String] == [path, "--agent"])
    }
}
