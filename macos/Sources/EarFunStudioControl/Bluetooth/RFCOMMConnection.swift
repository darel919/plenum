// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunCore
import Foundation
import IOBluetooth

enum RFCOMMError: Error, Equatable {
    case connectFailed(Int32)
    case noSerialService
    case channelFailed(Int32)
    case writeFailed(Int32)
}

/// Opens the earbuds' SPP channel and bridges IOBluetooth's callbacks into async code.
/// Runs on the main actor, where IOBluetooth delivers its callbacks.
@MainActor
final class RFCOMMConnection {
    private let device: IOBluetoothDevice
    private let delegate = ChannelDelegate()
    private var channel: IOBluetoothRFCOMMChannel?

    init(device: IOBluetoothDevice) {
        self.device = device
    }

    /// Connects and returns the channel plus the ordered stream of received byte chunks.
    func open() async throws -> (channel: IOBluetoothRFCOMMChannel, incoming: AsyncStream<[UInt8]>) {
        let channelID = try await serialChannelID()
        try await openChannel(channelID)
        guard let channel else { throw RFCOMMError.channelFailed(-1) }
        return (channel, delegate.incoming)
    }

    func close() {
        channel?.close()
        channel = nil
        delegate.finish()
    }

    private func serialChannelID() async throws -> BluetoothRFCOMMChannelID {
        if !device.isConnected() {
            let status = device.openConnection()
            guard status == 0 else { throw RFCOMMError.connectFailed(status) }
        }
        let query = SDPQueryWaiter()
        let started = device.performSDPQuery(query)
        guard started == 0 else { throw RFCOMMError.connectFailed(started) }
        try await query.wait()
        let uuid = IOBluetoothSDPUUID(uuid16: TW230Model.sppServiceClassID)
        guard let record = device.getServiceRecord(for: uuid) else { throw RFCOMMError.noSerialService }
        var channelID: BluetoothRFCOMMChannelID = 0
        guard record.getRFCOMMChannelID(&channelID) == 0 else { throw RFCOMMError.noSerialService }
        return channelID
    }

    private func openChannel(_ channelID: BluetoothRFCOMMChannelID) async throws {
        var opened: IOBluetoothRFCOMMChannel?
        let started = device.openRFCOMMChannelAsync(&opened, withChannelID: channelID, delegate: delegate)
        guard started == 0, let opened else { throw RFCOMMError.channelFailed(started) }
        channel = opened
        try await delegate.waitForOpen()
    }
}

/// Resumes when the SDP query finishes. IOBluetooth calls `sdpQueryComplete` on its target.
@MainActor
final class SDPQueryWaiter: NSObject {
    private var continuation: CheckedContinuation<Void, Error>?
    private var result: Int32?

    func wait() async throws {
        if let result {
            guard result == 0 else { throw RFCOMMError.connectFailed(result) }
            return
        }
        try await withCheckedThrowingContinuation { continuation = $0 }
    }

    @objc func sdpQueryComplete(_ device: IOBluetoothDevice, status: IOReturn) {
        result = status
        guard let continuation else { return }
        self.continuation = nil
        if status == 0 {
            continuation.resume()
        } else {
            continuation.resume(throwing: RFCOMMError.connectFailed(status))
        }
    }
}

/// Receives channel callbacks. Bytes go into one ordered stream so the session sees them in arrival order.
@MainActor
final class ChannelDelegate: NSObject, @preconcurrency IOBluetoothRFCOMMChannelDelegate {
    let incoming: AsyncStream<[UInt8]>
    private let incomingSink: AsyncStream<[UInt8]>.Continuation
    private var openContinuation: CheckedContinuation<Void, Error>?
    private var openStatus: Int32?

    override init() {
        (incoming, incomingSink) = AsyncStream.makeStream(of: [UInt8].self)
        super.init()
    }

    func waitForOpen() async throws {
        if let openStatus {
            guard openStatus == 0 else { throw RFCOMMError.channelFailed(openStatus) }
            return
        }
        try await withCheckedThrowingContinuation { openContinuation = $0 }
    }

    func finish() {
        incomingSink.finish()
    }

    func rfcommChannelOpenComplete(_ channel: IOBluetoothRFCOMMChannel!, status error: IOReturn) {
        openStatus = error
        guard let openContinuation else { return }
        self.openContinuation = nil
        if error == 0 {
            openContinuation.resume()
        } else {
            openContinuation.resume(throwing: RFCOMMError.channelFailed(error))
        }
    }

    func rfcommChannelData(_ channel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!, length dataLength: Int) {
        incomingSink.yield(Array(UnsafeRawBufferPointer(start: dataPointer, count: dataLength)))
    }

    func rfcommChannelClosed(_ channel: IOBluetoothRFCOMMChannel!) {
        incomingSink.finish()
    }
}

/// Writes frames to an open channel. IOBluetooth's synchronous write runs on the main actor.
final class RFCOMMLink: EarbudLink, @unchecked Sendable {
    private let channel: IOBluetoothRFCOMMChannel

    init(channel: IOBluetoothRFCOMMChannel) {
        self.channel = channel
    }

    func write(_ bytes: [UInt8]) async throws {
        let channel = channel
        try await MainActor.run {
            var buffer = bytes
            let status = buffer.withUnsafeMutableBytes { raw in
                channel.writeSync(raw.baseAddress, length: UInt16(bytes.count))
            }
            guard status == 0 else { throw RFCOMMError.writeFailed(status) }
        }
    }
}
