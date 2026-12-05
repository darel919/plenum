// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// Asks GitHub for the latest release. Each check is one request, made at launch or when the user asks.
enum UpdateChecker {
    static func latestRelease(repository: String) async throws -> Release {
        var request = URLRequest(url: try ReleaseFeed.latestURL(repository: repository))
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Plenum", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15
        return try ReleaseFeed.latest(from: try await UpdateTransfer.data(for: request))
    }
}
