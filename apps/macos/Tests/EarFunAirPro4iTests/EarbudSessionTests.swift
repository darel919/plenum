// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import EarFunAirPro4i

/// Records every frame the session writes, in order, with the time it was written.
actor RecordingLink: EarbudLink {
    private(set) var writes: [[UInt8]] = []
    private(set) var writeTimes: [ContinuousClock.Instant] = []

    func write(_ bytes: [UInt8]) async throws {
        writes.append(bytes)
        writeTimes.append(ContinuousClock.now)
    }

    func commandCodes() -> [UInt16] {
        writes.compactMap { bytes in bytes.count >= 3 ? UInt16(bytes[1]) << 8 | UInt16(bytes[2]) : nil }
    }
}

struct EarbudSessionTests {
    private static let quick = EarbudSession.Timing(
        readTimeout: .milliseconds(200),
        frameGap: .milliseconds(5),
        verifyDelay: .seconds(60)
    )

    @Test func readReturnsTheReplyFrame() async throws {
        let link = RecordingLink()
        let session = EarbudSession(link: link, timing: Self.quick)
        async let reply = session.read(.batteryRead)
        try await Task.sleep(for: .milliseconds(30))
        await session.receive(try EFFrame(command: 0x1014, payload: [80, 79]).encoded())
        let frame = try await reply
        #expect(frame.payload == [80, 79])
        #expect(await link.commandCodes() == [0x1014])
    }

    @Test func readTimesOutWithoutAReply() async throws {
        let session = EarbudSession(link: RecordingLink(), timing: Self.quick)
        await #expect(throws: EarbudSession.SessionError.timedOut(0x1010)) {
            try await session.read(.firmwareRead)
        }
    }

    @Test func rejectsReadsOfWriteOpcodes() async {
        let session = EarbudSession(link: RecordingLink(), timing: Self.quick)
        await #expect(throws: EarbudSession.SessionError.notReadable(0x2085)) {
            try await session.read(.noiseModeWrite)
        }
    }

    @Test func framesAreSpacedByTheGap() async throws {
        let link = RecordingLink()
        let timing = EarbudSession.Timing(
            readTimeout: .milliseconds(200), frameGap: .milliseconds(60), verifyDelay: .seconds(60))
        let session = EarbudSession(link: link, timing: timing)
        try await session.send(.setNoise(.anc))
        try await session.send(.setAmbient(.natural))
        let times = await link.writeTimes
        #expect(times.count == 2)
        if times.count == 2 {
            #expect(times[0].duration(to: times[1]) >= .milliseconds(50))
        }
    }

    @Test func writesAreReadBackAfterTheVerifyDelay() async throws {
        let link = RecordingLink()
        let timing = EarbudSession.Timing(
            readTimeout: .milliseconds(20), frameGap: .milliseconds(1), verifyDelay: .milliseconds(30))
        let session = EarbudSession(link: link, timing: timing)
        try await session.send(.setNoise(.anc))
        try await Task.sleep(for: .milliseconds(200))
        #expect(await link.commandCodes() == [Opcode.noiseModeWrite.rawValue, Opcode.noiseModeRead.rawValue])
    }

    @Test func closingFailsAPendingRead() async throws {
        let session = EarbudSession(link: RecordingLink(), timing: Self.quick)
        let pending = Task { try await session.read(.firmwareRead) }
        try await Task.sleep(for: .milliseconds(20))
        await session.close(reason: "test")
        await #expect(throws: EarbudSession.SessionError.closed) {
            _ = try await pending.value
        }
    }
}
