// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

enum SystemAudioStreamError: Error, Equatable {
    case noLANAddress
    case needsStereo(Int)
}

/// One playback of the Mac's system audio: capture, FLAC encoding and the LAN server, started and stopped together.
@MainActor
final class SystemAudioStreamer {
    private let capture = SystemAudioCapture()
    private var server: FLACStreamServer?

    /// Starts capture and serving. Returns the URL a speaker should load.
    func start() async throws -> URL {
        stop()
        let format = try capture.open()
        guard format.channels == 2 else { throw SystemAudioStreamError.needsStereo(format.channels) }
        guard let host = LANAddress.ipv4() else { throw SystemAudioStreamError.noLANAddress }
        let pump = try FLACEncodingPump(sampleRate: format.sampleRate, channels: format.channels)
        let server = FLACStreamServer()
        let port = try await server.start(header: pump.header)
        self.server = server
        try capture.start { samples in
            pump.push(samples) { frame in server.publish(frame) }
        }
        return URL(string: "http://\(host):\(port)\(server.path)")!
    }

    func stop() {
        capture.close()
        server?.stop()
        server = nil
    }
}
