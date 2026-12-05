// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore
import Testing

struct ReleaseFeedTests {
    private let tag = "v0.1.0-20261205-77a1b2c3"

    /// Builds a GitHub release response. `assets` maps each asset name to its download link.
    private func feed(tag: String? = nil, assets: [String: String]? = nil) -> Data {
        let tagName = tag ?? self.tag
        let base = "https://github.com/darel919/plenum/releases/download/\(tagName)/"
        let urls =
            assets ?? [
                "Plenum-\(tagName).zip": base + "Plenum-\(tagName).zip",
                "Plenum-\(tagName).zip.sha256": base + "Plenum-\(tagName).zip.sha256",
            ]
        let entries = urls.map { #"{"name":"\#($0.key)","browser_download_url":"\#($0.value)"}"# }
        return Data(#"{"tag_name":"\#(tagName)","assets":[\#(entries.joined(separator: ","))]}"#.utf8)
    }

    @Test func readsTheTagAndBothAssetLinks() throws {
        let release = try ReleaseFeed.latest(from: feed())
        #expect(release.tag.description == tag)
        #expect(release.archiveURL.lastPathComponent == "Plenum-\(tag).zip")
        #expect(release.checksumURL.lastPathComponent == "Plenum-\(tag).zip.sha256")
    }

    @Test func refusesAReleaseWithoutItsArchive() {
        let onlyChecksum = ["Plenum-\(tag).zip.sha256": "https://github.com/x/y.sha256"]
        #expect(throws: UpdateError.missingAsset("Plenum-\(tag).zip")) {
            try ReleaseFeed.latest(from: feed(assets: onlyChecksum))
        }
    }

    @Test func refusesDownloadsOverPlainHTTP() {
        let plain = [
            "Plenum-\(tag).zip": "http://example.com/Plenum.zip",
            "Plenum-\(tag).zip.sha256": "https://example.com/Plenum.zip.sha256",
        ]
        #expect(throws: UpdateError.insecureURL) { try ReleaseFeed.latest(from: feed(assets: plain)) }
    }

    @Test func refusesATagThatIsNotAReleaseName() {
        #expect(throws: UpdateError.badFeed) { try ReleaseFeed.latest(from: feed(tag: "latest")) }
    }

    /// The commit part of a tag is a git short hash, so it is hex. A non-hex suffix such as `77hsgyuq` cannot be
    /// a commit and is refused.
    @Test func refusesATagWhoseCommitIsNotHex() {
        #expect(throws: UpdateError.badFeed) {
            try ReleaseFeed.latest(from: feed(tag: "v0.0.1-20261205-77hsgyuq"))
        }
    }

    @Test func buildsTheGitHubLatestReleaseURL() throws {
        let url = try ReleaseFeed.latestURL(repository: "darel919/plenum")
        #expect(url.absoluteString == "https://api.github.com/repos/darel919/plenum/releases/latest")
    }

    @Test func refusesRepositoryNamesThatCouldEscapeTheAPIPath() {
        for name in ["plenum", "darel919/plenum/../other", "darel919/ple num", ""] {
            #expect(throws: UpdateError.badRepository) { try ReleaseFeed.latestURL(repository: name) }
        }
    }
}
