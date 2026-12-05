// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore
import Testing

struct ProfileURLTests {
    @Test func acceptsHTTPSLinksAndTrimsSpaces() throws {
        let url = try ProfileURL.secure("  https://example.com/profile.txt \n")
        #expect(url.absoluteString == "https://example.com/profile.txt")
    }

    @Test func refusesPlainHTTPAndOtherSchemes() {
        for text in ["http://example.com/profile.txt", "file:///tmp/profile.txt", "ftp://example.com/profile.txt"] {
            #expect(throws: ProfileURLError.notHTTPS) { try ProfileURL.secure(text) }
        }
    }

    @Test func refusesTextThatIsNotALink() {
        #expect(throws: ProfileURLError.notHTTPS) { try ProfileURL.secure("not a link") }
        #expect(throws: ProfileURLError.notHTTPS) { try ProfileURL.secure("https://") }
    }

    @Test func refusesAProfileLargerThanTheLimit() throws {
        try ProfileURL.checkSize(ProfileURL.maxBytes)
        #expect(throws: ProfileURLError.tooLarge) { try ProfileURL.checkSize(ProfileURL.maxBytes + 1) }
    }
}
