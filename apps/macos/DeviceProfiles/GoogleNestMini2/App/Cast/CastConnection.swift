// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import GoogleNestMini2
import Network

enum CastConnectionError: Error, Equatable {
    case closed(String)
}

/// The TLS socket to a Cast receiver (port 8009 from the Bonjour record) and its incoming messages.
/// Frames are split and decoded by GoogleNestMini2's `CastStreamParser`; this type only moves bytes.
@MainActor
final class CastConnection {
    let messages: AsyncStream<CastMessage>
    private let connection: NWConnection
    private let continuation: AsyncStream<CastMessage>.Continuation
    private var parser = CastStreamParser()
    private var readyWaiter: CheckedContinuation<Void, Error>?

    init(endpoint: NWEndpoint) {
        let tls = NWProtocolTLS.Options()
        // Receivers present a self-signed certificate that no public CA signs, so the chain
        // cannot be validated. The socket stays on the local network. Certificate pinning is
        // not implemented; see DeviceProfiles/GoogleNestMini2/STATUS.md.
        sec_protocol_options_set_verify_block(tls.securityProtocolOptions, { _, _, complete in complete(true) }, .main)
        connection = NWConnection(to: endpoint, using: NWParameters(tls: tls))
        (messages, continuation) = AsyncStream.makeStream()
    }

    /// Opens the socket and returns once TLS is ready. Throws if the receiver refuses or drops it first.
    func open() async throws {
        try await withCheckedThrowingContinuation { (resume: CheckedContinuation<Void, Error>) in
            readyWaiter = resume
            connection.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in self?.handleState(state) }
            }
            connection.start(queue: .main)
        }
        receiveNext()
    }

    func send(_ message: CastMessage) throws {
        let frame = try CastFrame.encode(message)
        connection.send(content: Data(frame), completion: .contentProcessed { _ in })
    }

    func close() {
        connection.cancel()
        finish()
    }

    private func handleState(_ state: NWConnection.State) {
        switch state {
        case .ready:
            readyWaiter?.resume()
            readyWaiter = nil
        case .failed(let error):
            readyWaiter?.resume(throwing: CastConnectionError.closed(error.localizedDescription))
            readyWaiter = nil
            finish()
        case .cancelled:
            readyWaiter?.resume(throwing: CastConnectionError.closed("cancelled"))
            readyWaiter = nil
            finish()
        default:
            break
        }
    }

    private func receiveNext() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: CastFrame.maxBodyLength + 4) {
            [weak self] data, _, isComplete, error in
            Task { @MainActor in self?.handleReceive(data: data, isComplete: isComplete, error: error) }
        }
    }

    private func handleReceive(data: Data?, isComplete: Bool, error: NWError?) {
        if let data, !data.isEmpty {
            do {
                for message in try parser.feed([UInt8](data)) { continuation.yield(message) }
            } catch {
                connection.cancel()
                finish()
                return
            }
        }
        if error != nil || isComplete {
            finish()
        } else {
            receiveNext()
        }
    }

    /// Ends `messages`, which tells the session the socket is gone.
    private func finish() {
        continuation.finish()
    }
}
