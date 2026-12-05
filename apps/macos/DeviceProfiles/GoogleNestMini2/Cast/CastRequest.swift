// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import PlenumCore

/// The Cast V2 namespaces and endpoint IDs this app uses. Volume and status run on the
/// receiver's own channel. Playback launches the default media receiver and loads a URL into it.
public enum CastNamespace {
    public static let connection = "urn:x-cast:com.google.cast.tp.connection"
    public static let heartbeat = "urn:x-cast:com.google.cast.tp.heartbeat"
    public static let receiver = "urn:x-cast:com.google.cast.receiver"
    public static let media = "urn:x-cast:com.google.cast.media"
    public static let senderID = "sender-0"
    public static let receiverID = "receiver-0"
}

/// Builds the JSON control messages a sender sends to a Cast receiver.
public enum CastRequest {
    /// The app ID of the default media receiver, which plays a URL the sender supplies.
    public static let defaultMediaReceiverAppID = "CC1AD845"

    /// Opens a virtual connection to `destination`: the receiver itself, or a launched app's transport.
    public static func connect(to destination: String = CastNamespace.receiverID) -> CastMessage {
        message(namespace: CastNamespace.connection, destination: destination, object: ["type": "CONNECT"])
    }

    public static func ping() -> CastMessage {
        message(namespace: CastNamespace.heartbeat, object: ["type": "PING"])
    }

    /// Answers a receiver's PING. Receivers close the channel if these stop arriving.
    public static func pong() -> CastMessage {
        message(namespace: CastNamespace.heartbeat, object: ["type": "PONG"])
    }

    public static func getStatus(requestID: Int) -> CastMessage {
        message(namespace: CastNamespace.receiver, object: ["type": "GET_STATUS", "requestId": requestID])
    }

    /// Sets the receiver's output level. The level is clamped to the 0...1 range the receiver accepts.
    public static func setVolume(level: Double, requestID: Int) -> CastMessage {
        let clamped = min(max(level, 0), 1)
        return message(
            namespace: CastNamespace.receiver,
            object: [
                "type": "SET_VOLUME", "requestId": requestID, "volume": ["level": clamped],
            ])
    }

    public static func setMuted(_ muted: Bool, requestID: Int) -> CastMessage {
        message(
            namespace: CastNamespace.receiver,
            object: [
                "type": "SET_VOLUME", "requestId": requestID, "volume": ["muted": muted],
            ])
    }

    public static func launch(appID: String, requestID: Int) -> CastMessage {
        message(namespace: CastNamespace.receiver, object: ["type": "LAUNCH", "appId": appID, "requestId": requestID])
    }

    /// Plays `contentURL` on the launched app. `streamType` is LIVE because the source has no end.
    public static func load(contentURL: String, contentType: String, session: CastApplicationSession, requestID: Int)
        -> CastMessage
    {
        let media: [String: Any] = [
            "contentId": contentURL,
            "contentType": contentType,
            "streamType": "LIVE",
            "metadata": ["metadataType": 0, "title": "Plenum"],
        ]
        return message(
            namespace: CastNamespace.media, destination: session.transportID,
            object: [
                "type": "LOAD", "requestId": requestID, "sessionId": session.sessionID,
                "autoplay": true, "media": media,
            ])
    }

    public static func stop(session: CastApplicationSession, requestID: Int) -> CastMessage {
        message(
            namespace: CastNamespace.receiver,
            object: [
                "type": "STOP", "requestId": requestID, "sessionId": session.sessionID,
            ])
    }

    private static func message(
        namespace: String, destination: String = CastNamespace.receiverID, object: [String: Any]
    ) -> CastMessage {
        let data = (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data()
        let text = String(decoding: data, as: UTF8.self)
        return CastMessage(
            sourceID: CastNamespace.senderID,
            destinationID: destination,
            namespace: namespace,
            payload: .utf8(text)
        )
    }
}

/// A running app on the receiver. `transportID` is where messages for the app go after CONNECT.
public struct CastApplicationSession: Equatable, Sendable {
    public let appID: String
    public let sessionID: String
    public let transportID: String

    public init(appID: String, sessionID: String, transportID: String) {
        self.appID = appID
        self.sessionID = sessionID
        self.transportID = transportID
    }

    /// The session for `appID` in a RECEIVER_STATUS reply, or nil when that app is not running.
    public static func running(appID: String, in message: CastMessage) -> CastApplicationSession? {
        guard let object = jsonObject(message, namespace: CastNamespace.receiver),
            object["type"] as? String == "RECEIVER_STATUS",
            let status = object["status"] as? [String: Any],
            let applications = status["applications"] as? [[String: Any]]
        else { return nil }
        for application in applications where application["appId"] as? String == appID {
            guard let sessionID = application["sessionId"] as? String,
                let transportID = application["transportId"] as? String
            else { continue }
            return CastApplicationSession(appID: appID, sessionID: sessionID, transportID: transportID)
        }
        return nil
    }
}

/// The receiver's output volume as reported in a RECEIVER_STATUS reply. Either field may be absent.
public struct CastVolume: Equatable, Sendable {
    public var level: Double?
    public var muted: Bool?

    public init(level: Double?, muted: Bool?) {
        self.level = level
        self.muted = muted
    }

    /// Reads the volume from a RECEIVER_STATUS message, or returns nil for any other message.
    public static func reported(by message: CastMessage) -> CastVolume? {
        guard let object = jsonObject(message, namespace: CastNamespace.receiver),
            object["type"] as? String == "RECEIVER_STATUS",
            let status = object["status"] as? [String: Any],
            let volume = status["volume"] as? [String: Any]
        else { return nil }
        return CastVolume(level: volume["level"] as? Double, muted: volume["muted"] as? Bool)
    }
}

private func jsonObject(_ message: CastMessage, namespace: String) -> [String: Any]? {
    guard message.namespace == namespace, case .utf8(let text) = message.payload else { return nil }
    return (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any]
}
