// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import Network

/// Serves one live FLAC stream to the LAN. A speaker fetches `/<token>.flac`; any other request gets
/// 404. The token is random for each server, so only the sender that was given the URL can read the audio.
///
/// Every piece of state is confined to `queue`. Callers may use `publish` from any thread.
final class FLACStreamServer: @unchecked Sendable {
    /// A subscriber this far behind is dropped rather than letting memory grow with the backlog.
    static let maxPendingSends = 64

    let token: String
    private let queue = DispatchQueue(label: "plenum.flac-stream")
    private var listener: NWListener?
    private var header: [UInt8] = []
    private var subscribers: [ObjectIdentifier: Subscriber] = [:]
    private var isReady = false

    init(token: String = FLACStreamServer.makeToken()) {
        self.token = token
    }

    var path: String { "/\(token).flac" }

    /// Starts listening with `header` (the `fLaC` marker and STREAMINFO) sent first to every subscriber.
    /// Returns the port once the listener is ready.
    func start(header: [UInt8]) async throws -> UInt16 {
        self.header = header
        let listener = try NWListener(using: .tcp)
        self.listener = listener
        return try await withCheckedThrowingContinuation { continuation in
            listener.stateUpdateHandler = { [weak self] state in
                self?.handleListenerState(state, listener: listener, continuation: continuation)
            }
            listener.newConnectionHandler = { [weak self] connection in
                self?.accept(connection)
            }
            listener.start(queue: queue)
        }
    }

    /// Sends one encoded frame to every subscriber. Safe to call from the audio thread.
    func publish(_ frame: [UInt8]) {
        queue.async { [self] in
            let data = Data(frame)
            for subscriber in subscribers.values {
                send(data, to: subscriber)
            }
        }
    }

    func stop() {
        queue.async { [self] in
            listener?.cancel()
            listener = nil
            for subscriber in subscribers.values { subscriber.connection.cancel() }
            subscribers.removeAll()
            isReady = false
        }
    }

    private func handleListenerState(
        _ state: NWListener.State,
        listener: NWListener,
        continuation: CheckedContinuation<UInt16, Error>
    ) {
        switch state {
        case .ready where !isReady:
            isReady = true
            continuation.resume(returning: listener.port?.rawValue ?? 0)
        case .failed(let error):
            if !isReady { continuation.resume(throwing: error) }
            stop()
        default:
            break
        }
    }

    private func accept(_ connection: NWConnection) {
        connection.start(queue: queue)
        readRequest(connection, buffered: Data())
    }

    private func readRequest(_ connection: NWConnection, buffered: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, isComplete, error in
            var received = buffered
            if let data { received.append(data) }
            if received.range(of: Data("\r\n\r\n".utf8)) != nil {
                self?.respond(to: connection, request: received)
            } else if isComplete || error != nil || received.count > 8192 {
                connection.cancel()
            } else {
                self?.readRequest(connection, buffered: received)
            }
        }
    }

    private func respond(to connection: NWConnection, request: Data) {
        guard requestsStream(request) else {
            connection.send(
                content: Data("HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n".utf8),
                completion: .contentProcessed { _ in
                    connection.cancel()
                })
            return
        }
        let head = "HTTP/1.1 200 OK\r\nContent-Type: audio/flac\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        let key = ObjectIdentifier(connection)
        let subscriber = Subscriber(connection: connection)
        subscribers[key] = subscriber
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled:
                self?.forget(key)
            default:
                break
            }
        }
        send(Data(head.utf8) + Data(header), to: subscriber)
    }

    /// Runs on `queue`, where connection state updates are delivered.
    private func forget(_ key: ObjectIdentifier) {
        subscribers[key] = nil
    }

    private func requestsStream(_ request: Data) -> Bool {
        let line = request.prefix { $0 != 0x0D }
        let parts = String(decoding: line, as: UTF8.self).split(separator: " ")
        return parts.count >= 2 && parts[0] == "GET" && parts[1] == Substring(path)
    }

    private func send(_ data: Data, to subscriber: Subscriber) {
        guard subscriber.pendingSends < Self.maxPendingSends else {
            subscriber.connection.cancel()
            forget(ObjectIdentifier(subscriber.connection))
            return
        }
        subscriber.pendingSends += 1
        subscriber.connection.send(
            content: data,
            completion: .contentProcessed { [weak self] _ in
                self?.queue.async { subscriber.pendingSends -= 1 }
            })
    }

    private static func makeToken() -> String {
        (0..<16).map { _ in String(format: "%02x", UInt8.random(in: 0...255)) }.joined()
    }

    /// One listener connection that has been sent the stream. `pendingSends` is touched only on `queue`.
    private final class Subscriber: @unchecked Sendable {
        let connection: NWConnection
        var pendingSends = 0

        init(connection: NWConnection) {
            self.connection = connection
        }
    }
}
