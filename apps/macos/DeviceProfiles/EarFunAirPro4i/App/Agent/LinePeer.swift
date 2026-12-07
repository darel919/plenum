// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Darwin
import Foundation
import PlenumCore

/// One end of a JSON-line connection between the agent and a window. Reads and writes are non-blocking and run on
/// the main queue, so a window that reads slowly cannot stall the agent.
@MainActor
final class LinePeer {
    private let fd: Int32
    private var framer = LineFramer()
    private var outgoing = Data()
    private var readSource: DispatchSourceRead?
    private var writeSource: DispatchSourceWrite?
    private let onLine: @MainActor (Data) -> Void
    private let onClose: @MainActor () -> Void
    private(set) var isOpen = true

    init(
        fd: Int32,
        onLine: @escaping @MainActor (Data) -> Void,
        onClose: @escaping @MainActor () -> Void
    ) {
        self.fd = fd
        self.onLine = onLine
        self.onClose = onClose
    }

    /// Starts reading. The descriptor closes when the peer closes, after its read source has stopped.
    func start() {
        _ = fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK)
        let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: .main)
        source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.readAvailable() } }
        source.setCancelHandler { [fd] in Darwin.close(fd) }
        source.resume()
        readSource = source
    }

    func send<Message: Encodable>(_ message: Message) {
        guard isOpen, let data = try? JSONEncoder().encode(message) else { return }
        outgoing.append(LineFramer.frame(data))
        flush()
    }

    func close() {
        guard isOpen else { return }
        isOpen = false
        readSource?.cancel()
        writeSource?.cancel()
        readSource = nil
        writeSource = nil
        outgoing.removeAll()
        onClose()
    }

    private func readAvailable() {
        var buffer = [UInt8](repeating: 0, count: 64 * 1024)
        let count = Darwin.read(fd, &buffer, buffer.count)
        if count > 0 {
            for line in framer.append(Data(buffer[..<count])) where isOpen {
                onLine(line)
            }
        } else if count == 0 || errno != EAGAIN {
            close()
        }
    }

    private func flush() {
        guard isOpen else { return }
        while !outgoing.isEmpty {
            let written = outgoing.withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
            if written < 0 && errno == EAGAIN {
                waitUntilWritable()
                return
            }
            guard written > 0 else {
                close()
                return
            }
            outgoing.removeFirst(written)
        }
        writeSource?.cancel()
        writeSource = nil
    }

    /// The kernel buffer is full. Writing resumes when the reader drains it.
    private func waitUntilWritable() {
        guard writeSource == nil else { return }
        let source = DispatchSource.makeWriteSource(fileDescriptor: fd, queue: .main)
        source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.flush() } }
        source.resume()
        writeSource = source
    }
}
