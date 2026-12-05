// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore
import Testing

struct UpdateCheckTests {
    private func plist(commit: String? = "77a1b2c3", bundleID: String = AppBuild.bundleIdentifier) -> [String: Any] {
        var info: [String: Any] = [
            "CFBundleIdentifier": bundleID,
            "CFBundleShortVersionString": "0.1.0",
            "CFBundleVersion": "20261205",
        ]
        info["PlenumCommit"] = commit
        return info
    }

    private func release(_ tag: String) throws -> Release {
        Release(
            tag: try #require(ReleaseTag(tag)),
            archiveURL: try #require(URL(string: "https://example.com/Plenum.zip")),
            checksumURL: try #require(URL(string: "https://example.com/Plenum.zip.sha256"))
        )
    }

    @Test func readsTheTagFromTheBundle() throws {
        let build = try #require(AppBuild(infoDictionary: plist()))
        #expect(build.tag.description == "v0.1.0-20261205-77a1b2c3")
    }

    /// A `swift run` build has no commit, so it cannot tell whether a release is newer.
    @Test func treatsABundleWithoutACommitAsNotAReleaseBuild() {
        #expect(AppBuild(infoDictionary: plist(commit: nil)) == nil)
    }

    @Test func reportsUpToDateWhenTheCommitMatches() throws {
        let build = AppBuild(infoDictionary: plist())
        let latest = try release("v0.1.0-20261206-77a1b2c3")
        #expect(UpdateCheck.decide(build: build, latest: latest) == .upToDate)
    }

    @Test func offersTheReleaseWhenItsCommitDiffers() throws {
        let build = AppBuild(infoDictionary: plist())
        let latest = try release("v0.1.0-20261206-deadbeef")
        #expect(UpdateCheck.decide(build: build, latest: latest) == .available(latest))
    }

    @Test func doesNotOfferUpdatesToADevBuild() throws {
        let latest = try release("v0.1.0-20261206-deadbeef")
        #expect(UpdateCheck.decide(build: nil, latest: latest) == .notAReleaseBuild)
    }

    @Test func acceptsTheExactReleaseThatWasDownloaded() throws {
        try UpdateCheck.validatePackage(infoDictionary: plist(), expected: release("v0.1.0-20261205-77a1b2c3"))
    }

    @Test func refusesAnAppWithADifferentBundleIdentifier() throws {
        let expected = try release("v0.1.0-20261205-77a1b2c3")
        #expect(throws: UpdateError.wrongPackage) {
            try UpdateCheck.validatePackage(infoDictionary: plist(bundleID: "com.other.app"), expected: expected)
        }
    }

    @Test func refusesAnAppBuiltFromADifferentCommit() throws {
        let expected = try release("v0.1.0-20261205-77a1b2c3")
        #expect(throws: UpdateError.wrongPackage) {
            try UpdateCheck.validatePackage(infoDictionary: plist(commit: "deadbeef"), expected: expected)
        }
    }
}
