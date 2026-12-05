// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import Testing

@testable import GoogleNestMini2

struct CastMediaTests {
    private static let session = CastApplicationSession(appID: "CC1AD845", sessionID: "s-1", transportID: "transport-7")

    private static func object(_ message: CastMessage) throws -> [String: Any] {
        guard case .utf8(let text) = message.payload else { throw CastError.malformedProtobuf }
        return try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
    }

    @Test func launchAsksForTheDefaultMediaReceiverOnTheReceiver() throws {
        let message = CastRequest.launch(appID: CastRequest.defaultMediaReceiverAppID, requestID: 3)
        #expect(message.namespace == CastNamespace.receiver)
        #expect(message.destinationID == CastNamespace.receiverID)
        let body = try Self.object(message)
        #expect(body["type"] as? String == "LAUNCH")
        #expect(body["appId"] as? String == "CC1AD845")
        #expect(body["requestId"] as? Int == 3)
    }

    @Test func connectCanTargetAnAppTransport() {
        let message = CastRequest.connect(to: "transport-7")
        #expect(message.namespace == CastNamespace.connection)
        #expect(message.destinationID == "transport-7")
    }

    @Test func loadGoesToTheAppTransportWithALiveFLACURL() throws {
        let message = CastRequest.load(
            contentURL: "http://192.168.1.5:8090/a.flac", contentType: "audio/flac", session: Self.session, requestID: 4
        )
        #expect(message.namespace == CastNamespace.media)
        #expect(message.destinationID == "transport-7")
        let body = try Self.object(message)
        #expect(body["type"] as? String == "LOAD")
        #expect(body["sessionId"] as? String == "s-1")
        #expect(body["autoplay"] as? Bool == true)
        let media = try #require(body["media"] as? [String: Any])
        #expect(media["contentId"] as? String == "http://192.168.1.5:8090/a.flac")
        #expect(media["contentType"] as? String == "audio/flac")
        #expect(media["streamType"] as? String == "LIVE")
    }

    @Test func findsTheRunningAppAndItsTransport() throws {
        let status =
            #"{"type":"RECEIVER_STATUS","requestId":3,"status":{"applications":[{"appId":"CC1AD845","sessionId":"s-1","transportId":"transport-7"}]}}"#
        let reply = CastMessage(
            sourceID: "receiver-0", destinationID: "sender-0", namespace: CastNamespace.receiver, payload: .utf8(status)
        )
        #expect(CastApplicationSession.running(appID: "CC1AD845", in: reply) == Self.session)
        #expect(CastApplicationSession.running(appID: "OTHER", in: reply) == nil)
    }

    @Test func reportsNoSessionWhenTheAppIsNotRunning() {
        let status = #"{"type":"RECEIVER_STATUS","status":{"applications":[]}}"#
        let reply = CastMessage(
            sourceID: "receiver-0", destinationID: "sender-0", namespace: CastNamespace.receiver, payload: .utf8(status)
        )
        #expect(CastApplicationSession.running(appID: "CC1AD845", in: reply) == nil)
    }
}
