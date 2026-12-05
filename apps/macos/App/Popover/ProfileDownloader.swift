// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// Downloads an EQ profile over https. The download stops as soon as it passes the size limit.
enum ProfileDownloader {
    static func download(_ url: URL) async throws -> Data {
        let (bytes, response) = try await URLSession.shared.bytes(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ProfileURLError.badResponse
        }
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            try ProfileURL.checkSize(data.count)
        }
        return data
    }
}
