// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Reads GitHub's "latest release" response. Only https links are accepted, so an update is never fetched over a
/// plain connection.
public enum ReleaseFeed {
    public static func latestURL(repository: String) throws -> URL {
        guard repository.wholeMatch(of: /[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+/) != nil,
            let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest")
        else {
            throw UpdateError.badRepository
        }
        return url
    }

    public static func latest(from json: Data) throws -> Release {
        guard let feed = try? JSONDecoder().decode(Feed.self, from: json),
            let tag = ReleaseTag(feed.tagName)
        else {
            throw UpdateError.badFeed
        }
        return Release(
            tag: tag,
            archiveURL: try downloadURL(named: tag.archiveName, in: feed.assets),
            checksumURL: try downloadURL(named: tag.checksumName, in: feed.assets)
        )
    }

    private static func downloadURL(named name: String, in assets: [Feed.Asset]) throws -> URL {
        guard let asset = assets.first(where: { $0.name == name }) else {
            throw UpdateError.missingAsset(name)
        }
        guard let url = URL(string: asset.downloadURL), url.scheme == "https" else {
            throw UpdateError.insecureURL
        }
        return url
    }

    private struct Feed: Decodable {
        let tagName: String
        let assets: [Asset]

        struct Asset: Decodable {
            let name: String
            let downloadURL: String

            enum CodingKeys: String, CodingKey {
                case name
                case downloadURL = "browser_download_url"
            }
        }

        enum CodingKeys: String, CodingKey {
            case tagName = "tag_name"
            case assets
        }
    }
}
