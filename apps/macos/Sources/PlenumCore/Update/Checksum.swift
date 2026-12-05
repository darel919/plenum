// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CryptoKit
import Foundation

/// SHA-256 checks for release archives. The checksum file uses the `shasum -a 256` layout: one line per file.
public enum Checksum {
    public static func sha256Hex(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// Throws unless `data` hashes to the value the manifest lists for `fileName`.
    public static func verify(_ data: Data, against manifest: String, fileName: String) throws {
        guard let expected = expectedHash(in: manifest, for: fileName), expected == sha256Hex(of: data) else {
            throw UpdateError.checksumMismatch
        }
    }

    static func expectedHash(in manifest: String, for fileName: String) -> String? {
        for line in manifest.split(whereSeparator: \.isNewline) {
            let fields = line.split(whereSeparator: \.isWhitespace)
            guard fields.count == 2 else { continue }
            // shasum marks binary-mode entries with a leading `*` on the file name.
            let name = String(fields[1].drop(while: { $0 == "*" }))
            let hash = String(fields[0]).lowercased()
            if name == fileName, hash.count == 64, hash.allSatisfy(\.isHexDigit) {
                return hash
            }
        }
        return nil
    }
}
