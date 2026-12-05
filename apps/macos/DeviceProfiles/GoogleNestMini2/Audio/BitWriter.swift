// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// Appends big-endian bit fields to a byte buffer, as the FLAC bitstream requires.
struct BitWriter {
    private(set) var bytes: [UInt8] = []
    private var current: UInt8 = 0
    private var currentCount = 0

    mutating func write(_ value: UInt64, bits: Int) {
        for shift in stride(from: bits - 1, through: 0, by: -1) {
            current = current << 1 | UInt8((value >> UInt64(shift)) & 1)
            currentCount += 1
            if currentCount == 8 {
                bytes.append(current)
                current = 0
                currentCount = 0
            }
        }
    }

    mutating func writeByte(_ byte: UInt8) {
        write(UInt64(byte), bits: 8)
    }

    mutating func writeBytes(_ values: [UInt8]) {
        for byte in values { writeByte(byte) }
    }

    /// Pads the last byte with zero bits. Call it before reading `bytes` if the stream is not already aligned.
    mutating func alignToByte() {
        while currentCount != 0 { write(0, bits: 1) }
    }
}
