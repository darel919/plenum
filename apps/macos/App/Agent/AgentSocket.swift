// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Darwin
import Foundation

enum AgentSocketError: Error {
    case pathTooLong
    case failed(String)
}

/// Unix-domain stream sockets for the agent link. Foundation has no local-socket API, so these wrap the C calls.
enum AgentSocket {
    /// Listens on `path`. A socket file left behind by an agent that exited without cleaning up is replaced.
    static func listen(at path: String) throws -> Int32 {
        let address = try makeAddress(path)
        unlink(path)
        let fd = try makeSocket()
        guard withAddress(address, { Darwin.bind(fd, $0, $1) }) == 0 else {
            let error = failure("bind")
            Darwin.close(fd)
            throw error
        }
        guard Darwin.listen(fd, 8) == 0 else {
            let error = failure("listen")
            Darwin.close(fd)
            throw error
        }
        return fd
    }

    /// Connects to a listening agent. Returns a blocking socket, which `LinePeer` switches to non-blocking.
    static func connect(to path: String) throws -> Int32 {
        let address = try makeAddress(path)
        let fd = try makeSocket()
        guard withAddress(address, { Darwin.connect(fd, $0, $1) }) == 0 else {
            let error = failure("connect")
            Darwin.close(fd)
            throw error
        }
        return fd
    }

    /// A write to a socket whose reader has gone would otherwise raise SIGPIPE and end the process.
    static func ignoreBrokenPipe(_ fd: Int32) {
        var on: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size))
    }

    private static func makeSocket() throws -> Int32 {
        let fd = Darwin.socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw failure("socket") }
        ignoreBrokenPipe(fd)
        return fd
    }

    private static func makeAddress(_ path: String) throws -> sockaddr_un {
        var address = sockaddr_un()
        let bytes = path.utf8CString
        guard bytes.count <= MemoryLayout.size(ofValue: address.sun_path) else { throw AgentSocketError.pathTooLong }
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        address.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutableBytes(of: &address.sun_path) { buffer in
            for (index, byte) in bytes.enumerated() {
                buffer[index] = UInt8(bitPattern: byte)
            }
        }
        return address
    }

    private static func withAddress<Result>(
        _ address: sockaddr_un, _ body: (UnsafePointer<sockaddr>, socklen_t) -> Result
    ) -> Result {
        var copy = address
        return withUnsafePointer(to: &copy) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                body($0, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
    }

    private static func failure(_ call: String) -> AgentSocketError {
        .failed("\(call) failed: \(String(cString: strerror(errno)))")
    }
}
