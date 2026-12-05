// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

/// Rules for EQ profiles that the user imports from a link.
public enum ProfileURL {
    /// Large enough for any AutoEQ or EqualizerAPO profile, small enough to stop a runaway download.
    public static let maxBytes = 1_000_000

    /// Only https links are accepted, so a profile is never fetched over a plain connection.
    public static func secure(_ text: String) throws -> URL {
        guard
            let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
            url.scheme?.lowercased() == "https",
            url.host?.isEmpty == false
        else {
            throw ProfileURLError.notHTTPS
        }
        return url
    }

    public static func checkSize(_ byteCount: Int) throws {
        guard byteCount <= maxBytes else { throw ProfileURLError.tooLarge }
    }
}

public enum ProfileURLError: Error, Equatable {
    case notHTTPS
    case tooLarge
    case badResponse
}

extension ProfileURLError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .notHTTPS:
            return "Enter a full https:// link."
        case .tooLarge:
            return "The profile is larger than 1 MB."
        case .badResponse:
            return "The site did not return the profile."
        }
    }
}
