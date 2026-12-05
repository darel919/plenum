// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

public enum UpdateError: Error, Equatable {
    case badRepository
    case badFeed
    case missingAsset(String)
    case insecureURL
    case badResponse
    case checksumMismatch
    case wrongPackage
    case unpackFailed
    case signatureInvalid
    case notWritable(String)
}

extension UpdateError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .badRepository:
            return "The update repository setting is not valid."
        case .badFeed:
            return "The update server sent a release that Plenum cannot read."
        case .missingAsset(let name):
            return "The release has no \(name) file."
        case .insecureURL:
            return "The release link is not https, so Plenum will not download it."
        case .badResponse:
            return "The update server did not return a release."
        case .checksumMismatch:
            return "The download does not match its checksum. Nothing was installed."
        case .wrongPackage:
            return "The download is not the release it claims to be. Nothing was installed."
        case .unpackFailed:
            return "The download could not be unpacked. Nothing was installed."
        case .signatureInvalid:
            return "The downloaded app has an invalid code signature. Nothing was installed."
        case .notWritable(let folder):
            return
                "Plenum cannot replace itself in \(folder). Move Plenum to a folder you can write to, then try again."
        }
    }
}
