// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Byte pipe to the earbuds (RFCOMM channel or a test double). Incoming bytes are
/// handed back to `EarbudSession.receive(_:)` by whoever owns the link.
public protocol EarbudLink: Sendable {
    func write(_ bytes: [UInt8]) async throws
}

/// Owns one connection. Frames go out one at a time with a gap between them, a read
/// waits for its reply, and every write is read back after a delay so the UI can
/// correct itself if the earbuds did not keep the value.
public actor EarbudSession {
    public struct Timing: Sendable {
        public var readTimeout: Duration
        public var frameGap: Duration
        public var verifyDelay: Duration

        public static let device = Timing(
            readTimeout: .milliseconds(1000),
            frameGap: .milliseconds(50),
            verifyDelay: .milliseconds(3000)
        )

        public init(readTimeout: Duration, frameGap: Duration, verifyDelay: Duration) {
            self.readTimeout = readTimeout
            self.frameGap = frameGap
            self.verifyDelay = verifyDelay
        }
    }

    public enum Direction: Sendable, Equatable { case sent, received }

    public enum Event: Sendable, Equatable {
        case frame(EFFrame, Direction)
        case readTimedOut(UInt16)
        case closed(reason: String)
    }

    public enum SessionError: Error, Equatable {
        case timedOut(UInt16)
        case closed
        case notReadable(UInt16)
    }

    /// `id` distinguishes reads that share a code, so a stale timeout cannot expire a newer read.
    private struct PendingRead {
        let id: UInt64
        let code: UInt16
        let continuation: CheckedContinuation<EFFrame, Error>
    }

    public nonisolated let events: AsyncStream<Event>
    private let eventSink: AsyncStream<Event>.Continuation
    private let link: any EarbudLink
    private let timing: Timing
    private let clock = ContinuousClock()
    private var parser = EFStreamParser()
    private var queueTail: Task<Void, Never>?
    private var pendingRead: PendingRead?
    private var nextReadID: UInt64 = 0
    private var lastWriteAt: ContinuousClock.Instant?
    private var isClosed = false

    public init(link: any EarbudLink, timing: Timing = .device) {
        self.link = link
        self.timing = timing
        (events, eventSink) = AsyncStream.makeStream(of: Event.self)
    }

    /// Sends the frames for a command, then schedules a read-back of the value it changed.
    public func send(_ command: EarbudCommand) async throws {
        let frames = try command.frames()
        try await runExclusive { [self] in
            for frame in frames { try await self.transmit(frame) }
        }
        if let verifying = command.opcode.verifyingRead {
            scheduleVerification(of: verifying)
        }
    }

    /// Asks the earbuds for one value and returns the reply frame.
    public func read(_ opcode: Opcode) async throws -> EFFrame {
        guard opcode.isRead else { throw SessionError.notReadable(opcode.rawValue) }
        return try await runExclusive { [self] in
            try await self.requestReply(EFFrame(command: opcode.rawValue))
        }
    }

    /// Feeds bytes from the link into the frame parser.
    public func receive(_ bytes: [UInt8]) {
        for frame in parser.feed(bytes) {
            eventSink.yield(.frame(frame, .received))
            if let waiting = pendingRead, waiting.code == frame.command {
                pendingRead = nil
                waiting.continuation.resume(returning: frame)
            }
        }
    }

    public func close(reason: String) {
        guard !isClosed else { return }
        isClosed = true
        pendingRead?.continuation.resume(throwing: SessionError.closed)
        pendingRead = nil
        eventSink.yield(.closed(reason: reason))
        eventSink.finish()
    }

    private func runExclusive<T: Sendable>(_ work: @escaping @Sendable () async throws -> T) async throws -> T {
        let previous = queueTail
        let job = Task<T, Error> {
            _ = await previous?.value
            return try await work()
        }
        queueTail = Task { _ = try? await job.value }
        return try await job.value
    }

    private func requestReply(_ request: EFFrame) async throws -> EFFrame {
        nextReadID &+= 1
        let id = nextReadID
        return try await withCheckedThrowingContinuation { continuation in
            pendingRead = PendingRead(id: id, code: request.command, continuation: continuation)
            Task { await self.transmitOrFail(request, readID: id) }
            Task { await self.expireRead(id: id) }
        }
    }

    private func transmitOrFail(_ frame: EFFrame, readID: UInt64) async {
        do {
            try await transmit(frame)
        } catch {
            failRead(id: readID, with: error)
        }
    }

    private func expireRead(id: UInt64) async {
        try? await Task.sleep(for: timing.readTimeout)
        guard let waiting = pendingRead, waiting.id == id else { return }
        pendingRead = nil
        waiting.continuation.resume(throwing: SessionError.timedOut(waiting.code))
        eventSink.yield(.readTimedOut(waiting.code))
    }

    private func failRead(id: UInt64, with error: Error) {
        guard let waiting = pendingRead, waiting.id == id else { return }
        pendingRead = nil
        waiting.continuation.resume(throwing: error)
    }

    private func transmit(_ frame: EFFrame) async throws {
        if let last = lastWriteAt {
            let elapsed = last.duration(to: clock.now)
            if elapsed < timing.frameGap {
                try await Task.sleep(for: timing.frameGap - elapsed)
            }
        }
        lastWriteAt = clock.now
        try await link.write(frame.encoded())
        eventSink.yield(.frame(frame, .sent))
    }

    private func scheduleVerification(of opcode: Opcode) {
        Task {
            try? await Task.sleep(for: timing.verifyDelay)
            _ = try? await self.read(opcode)
        }
    }
}
