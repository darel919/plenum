// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import TestSupport
import Testing

@testable import GoogleNestMini2

struct CastCodecTests {
    /// Field tags worked out by hand from cast_channel.proto: 1 version, 2 source, 3 destination,
    /// 4 namespace, 5 payload type, 6 utf8 payload, 7 binary payload.
    private static func sample(_ payload: CastMessage.Payload) -> CastMessage {
        CastMessage(sourceID: "a", destinationID: "b", namespace: "n", payload: payload)
    }

    @Test func encodesUTF8MessageToGoldenFrame() throws {
        let frame = try CastFrame.encode(Self.sample(.utf8("x")))
        // length 0x10, then 08 00 | 12 01 61 | 1a 01 62 | 22 01 6e | 28 00 | 32 01 78
        #expect(RepoFixtures.hex(frame) == "00000010" + "08001201611a0162" + "22016e2800320178")
    }

    @Test func encodesBinaryMessageToGoldenFrame() throws {
        let frame = try CastFrame.encode(Self.sample(.binary([0xFF, 0xEE])))
        // length 0x11, then 08 00 | 12 01 61 | 1a 01 62 | 22 01 6e | 28 01 | 3a 02 ff ee
        #expect(RepoFixtures.hex(frame) == "00000011" + "08001201611a0162" + "22016e" + "2801" + "3a02ffee")
    }

    @Test func parserRoundTripsBothPayloadKinds() throws {
        let messages = [Self.sample(.utf8("hello")), Self.sample(.binary([1, 2, 3]))]
        let bytes = try messages.flatMap { try CastFrame.encode($0) }
        var parser = CastStreamParser()
        #expect(try parser.feed(bytes) == messages)
    }

    @Test func parserWaitsForSplitFrames() throws {
        let bytes = try CastFrame.encode(Self.sample(.utf8("split")))
        var parser = CastStreamParser()
        #expect(try parser.feed(Array(bytes[0..<7])).isEmpty)
        #expect(try parser.feed(Array(bytes[7...])) == [Self.sample(.utf8("split"))])
    }

    @Test func parserRejectsOversizedDeclaredLength() {
        var parser = CastStreamParser()
        #expect(throws: CastError.frameTooLarge(70_000)) {
            try parser.feed([0x00, 0x01, 0x11, 0x70])
        }
    }

    @Test func decoderSkipsUnknownFields() throws {
        // Unknown field 9 with varint value 5 (tag 0x48) is appended to a valid body.
        let body = Self.sample(.utf8("x")).encodedBody() + [0x48, 0x05]
        #expect(try CastMessage.decodeBody(body) == Self.sample(.utf8("x")))
    }

    @Test func decoderReportsMissingRequiredField() {
        // Body without the namespace field (4).
        let body: [UInt8] = [0x08, 0x00, 0x12, 0x01, 0x61, 0x1a, 0x01, 0x62, 0x28, 0x00, 0x32, 0x01, 0x78]
        #expect(throws: CastError.missingField(4)) {
            try CastMessage.decodeBody(body)
        }
    }

    @Test func decoderRejectsOtherProtocolVersions() {
        #expect(throws: CastError.unsupportedProtocolVersion) {
            try CastMessage.decodeBody([0x08, 0x01])
        }
    }

    @Test func setVolumeClampsLevelIntoReceiverRange() throws {
        let message = CastRequest.setVolume(level: 3.0, requestID: 7)
        guard case .utf8(let text) = message.payload else {
            Issue.record("expected JSON payload")
            return
        }
        let object = try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        #expect(object["type"] as? String == "SET_VOLUME")
        #expect((object["volume"] as? [String: Any])?["level"] as? Double == 1.0)
        #expect(message.namespace == CastNamespace.receiver)
        #expect(message.destinationID == CastNamespace.receiverID)
    }

    @Test func readsVolumeFromReceiverStatusOnly() throws {
        let status = #"{"type":"RECEIVER_STATUS","requestId":1,"status":{"volume":{"level":0.4,"muted":false}}}"#
        let reply = CastMessage(
            sourceID: CastNamespace.receiverID, destinationID: CastNamespace.senderID,
            namespace: CastNamespace.receiver, payload: .utf8(status)
        )
        #expect(CastVolume.reported(by: reply) == CastVolume(level: 0.4, muted: false))
        #expect(CastVolume.reported(by: CastRequest.ping()) == nil)
    }

    @Test func parsesTXTRecordIntoIdentity() {
        let txt = ["id": "abc", "fn": "Kitchen", "md": "Google Nest Mini", "ca": "201"]
        let identity = CastDeviceIdentity.parse(txt: txt)
        #expect(
            identity
                == CastDeviceIdentity(
                    uuid: "abc", friendlyName: "Kitchen", model: "Google Nest Mini", capabilityBits: 201))
        #expect(identity?.manifest == NestProfile.manifest)
    }

    @Test func rejectsTXTRecordMissingName() {
        #expect(CastDeviceIdentity.parse(txt: ["id": "abc", "md": "Google Nest Mini"]) == nil)
    }
}
