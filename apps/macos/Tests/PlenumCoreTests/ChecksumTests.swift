// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore
import Testing

struct ChecksumTests {
    private let archive = Data("abc".utf8)
    private let abcHash = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"

    @Test func hashesWithSHA256() {
        #expect(Checksum.sha256Hex(of: archive) == abcHash)
    }

    @Test func acceptsTheManifestLineForTheFile() throws {
        try Checksum.verify(archive, against: "\(abcHash)  Plenum-v1.zip\n", fileName: "Plenum-v1.zip")
    }

    /// `shasum -b` writes `*` before a binary-mode file name, and a release folds several files into one manifest.
    @Test func picksTheNamedFileFromAManifestWithSeveralEntries() throws {
        let manifest = """
            0000000000000000000000000000000000000000000000000000000000000000  Other.zip
            \(abcHash) *Plenum-v1.zip
            """
        try Checksum.verify(archive, against: manifest, fileName: "Plenum-v1.zip")
    }

    @Test func refusesBytesThatDoNotMatchTheManifest() {
        #expect(throws: UpdateError.checksumMismatch) {
            try Checksum.verify(Data("abd".utf8), against: "\(abcHash)  Plenum-v1.zip", fileName: "Plenum-v1.zip")
        }
    }

    @Test func refusesAFileMissingFromTheManifest() {
        #expect(throws: UpdateError.checksumMismatch) {
            try Checksum.verify(archive, against: "\(abcHash)  Other.zip", fileName: "Plenum-v1.zip")
        }
    }
}
