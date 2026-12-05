// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i

struct PRDFrameTests {
    @Test func encodesTheSpecHeaderAndPayload() throws {
        let frame = try PRDFrame(flags: 0x00, group: 0x03, opcode: 0x09, payload: [0x41])
        #expect(frame.encoded() == [0xFF, 0x04, 0x00, 0x01, 0x00, 0x0A, 0x03, 0x09, 0x41])
        #expect(frame.code == 0x0309)
    }

    @Test func decodesWhatItEncoded() throws {
        let frame = try PRDFrame(flags: 0x01, group: 0x0E, opcode: 0x0F, payload: [1, 2, 3])
        var parser = PRDStreamParser()
        #expect(parser.feed(frame.encoded()) == [frame])
    }

    @Test func holdsASplitFrameUntilComplete() throws {
        let frame = try PRDFrame(group: 0x02, opcode: 0x01, payload: [9, 9])
        var parser = PRDStreamParser()
        #expect(parser.feed(Array(frame.encoded().prefix(5))).isEmpty)
        #expect(parser.feed(Array(frame.encoded().dropFirst(5))) == [frame])
    }

    @Test func resyncsPastGarbageAndWrongVendor() throws {
        let good = try PRDFrame(group: 0x03, opcode: 0x09, payload: [0x42])
        let wrongVendor: [UInt8] = [0xFF, 0x04, 0x00, 0x00, 0x00, 0x0B, 0x03, 0x09]
        var parser = PRDStreamParser()
        #expect(parser.feed([0x11, 0x22] + wrongVendor + good.encoded()) == [good])
    }

    @Test func rejectsBadFlagsAndOversizedPayloads() {
        #expect(throws: PRDFrameError.invalidFlags(0x02)) { try PRDFrame(flags: 0x02, group: 0, opcode: 0) }
        #expect(throws: PRDFrameError.payloadTooLong(256)) {
            try PRDFrame(group: 0, opcode: 0, payload: Array(repeating: 0, count: 256))
        }
    }
}
