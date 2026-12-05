// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The checksums and frame-number coding a FLAC frame carries.
enum FLACChecksum {
    /// CRC-8, polynomial x^8+x^2+x+1, initial value 0. Guards the frame header.
    static func crc8(_ bytes: [UInt8]) -> UInt8 {
        var crc: UInt8 = 0
        for byte in bytes {
            crc ^= byte
            for _ in 0..<8 {
                crc = crc & 0x80 != 0 ? (crc << 1) ^ 0x07 : crc << 1
            }
        }
        return crc
    }

    /// CRC-16, polynomial 0x8005, initial value 0, big-endian. Guards the whole frame.
    static func crc16Bytes(_ bytes: [UInt8]) -> [UInt8] {
        var crc: UInt16 = 0
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 {
                crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x8005 : crc << 1
            }
        }
        return [UInt8(crc >> 8), UInt8(crc & 0xFF)]
    }

    /// The frame number in the UTF-8 style FLAC uses: one byte below 128, then longer forms up to 36 bits.
    static func codedNumber(_ value: Int) -> [UInt8] {
        if value < 0x80 { return [UInt8(value)] }
        var length = 2
        while value >= 1 << (5 * length + 1) { length += 1 }
        let lead = (UInt8(0xFF) << (8 - length)) | UInt8(value >> (6 * (length - 1)))
        let continuation = (0..<(length - 1)).reversed().map { index in
            UInt8(0x80 | (value >> (6 * index)) & 0x3F)
        }
        return [lead] + continuation
    }
}
