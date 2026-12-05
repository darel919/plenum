// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import GoogleNestMini2
import Network

enum CastSessionError: Error, Equatable {
    case launchTimedOut
}

/// A Cast V2 session on one receiver: connect, keep the heartbeat alive, read status, set volume,
/// and play a URL through the default media receiver. Replies go to the owner through `onVolume`
/// and `onEnd`; the owner decides what to show.
@MainActor
final class CastSession {
    var onVolume: ((CastVolume) -> Void)?
    var onEnd: (() -> Void)?

    /// Receivers drop a sender that stops pinging, so the interval stays well under their timeout.
    static let heartbeatInterval: Duration = .seconds(5)
    static let launchTimeout: Duration = .seconds(15)

    private let connection: CastConnection
    private var nextRequestID = 1
    private var heartbeat: Task<Void, Never>?
    private var reader: Task<Void, Never>?
    private var pendingLaunch: PendingLaunch?

    private struct PendingLaunch {
        let continuation: CheckedContinuation<CastApplicationSession, Error>
        let timeout: Task<Void, Never>
    }

    init(endpoint: NWEndpoint) {
        connection = CastConnection(endpoint: endpoint)
    }

    func start() async throws {
        try await connection.open()
        try connection.send(CastRequest.connect())
        try connection.send(CastRequest.getStatus(requestID: takeRequestID()))
        startHeartbeat()
        startReading()
    }

    func setVolume(_ level: Double) throws {
        try connection.send(CastRequest.setVolume(level: level, requestID: takeRequestID()))
    }

    func setMuted(_ muted: Bool) throws {
        try connection.send(CastRequest.setMuted(muted, requestID: takeRequestID()))
    }

    /// Starts the default media receiver and returns its session once the receiver reports it running.
    func launchMediaReceiver() async throws -> CastApplicationSession {
        let appID = CastRequest.defaultMediaReceiverAppID
        return try await withCheckedThrowingContinuation { continuation in
            let timeout = Task { [weak self] in
                try? await Task.sleep(for: Self.launchTimeout)
                self?.finishLaunch(.failure(CastSessionError.launchTimedOut))
            }
            pendingLaunch = PendingLaunch(continuation: continuation, timeout: timeout)
            do {
                try connection.send(CastRequest.launch(appID: appID, requestID: takeRequestID()))
            } catch {
                finishLaunch(.failure(error))
            }
        }
    }

    /// Opens the app's transport. Required before `load`, as with any Cast app.
    func connect(to app: CastApplicationSession) throws {
        try connection.send(CastRequest.connect(to: app.transportID))
    }

    func load(contentURL: String, contentType: String, into app: CastApplicationSession) throws {
        try connection.send(
            CastRequest.load(
                contentURL: contentURL, contentType: contentType, session: app, requestID: takeRequestID()
            ))
    }

    func stop(_ app: CastApplicationSession) throws {
        try connection.send(CastRequest.stop(session: app, requestID: takeRequestID()))
    }

    func close() {
        heartbeat?.cancel()
        reader?.cancel()
        finishLaunch(.failure(CancellationError()))
        connection.close()
    }

    private func takeRequestID() -> Int {
        defer { nextRequestID += 1 }
        return nextRequestID
    }

    private func finishLaunch(_ result: Result<CastApplicationSession, Error>) {
        guard let pending = pendingLaunch else { return }
        pendingLaunch = nil
        pending.timeout.cancel()
        pending.continuation.resume(with: result)
    }

    private func startHeartbeat() {
        heartbeat = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.heartbeatInterval)
                try? self?.connection.send(CastRequest.ping())
            }
        }
    }

    private func startReading() {
        reader = Task { [weak self] in
            guard let self else { return }
            for await message in self.connection.messages {
                self.handle(message)
            }
            self.finishLaunch(.failure(CastConnectionError.closed("receiver closed the connection")))
            self.onEnd?()
        }
    }

    private func handle(_ message: CastMessage) {
        if message.namespace == CastNamespace.heartbeat, message.payload == CastRequest.ping().payload {
            try? connection.send(CastRequest.pong())
        } else if let volume = CastVolume.reported(by: message) {
            onVolume?(volume)
        }
        if let app = CastApplicationSession.running(appID: CastRequest.defaultMediaReceiverAppID, in: message) {
            finishLaunch(.success(app))
        }
    }
}
