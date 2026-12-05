// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// The subset of protobuf wire encoding that Cast needs: varints and length-delimited fields.
/// Fixed-width fields are skipped when reading, because no Cast message field uses them.
enum ProtobufWire {
    enum Value: Equatable {
        case varint(UInt64)
        case bytes([UInt8])
    }

    struct Field: Equatable {
        let number: Int
        let value: Value
    }

    static func varint(_ value: UInt64) -> [UInt8] {
        var remaining = value
        var out: [UInt8] = []
        repeat {
            let low = UInt8(remaining & 0x7F)
            remaining >>= 7
            out.append(remaining == 0 ? low : low | 0x80)
        } while remaining != 0
        return out
    }

    static func encodeVarintField(_ number: Int, _ value: UInt64) -> [UInt8] {
        varint(UInt64(number << 3)) + varint(value)
    }

    static func encodeBytesField(_ number: Int, _ bytes: [UInt8]) -> [UInt8] {
        varint(UInt64(number << 3 | 2)) + varint(UInt64(bytes.count)) + bytes
    }

    static func decode(_ body: [UInt8]) throws -> [Field] {
        var reader = Reader(bytes: body)
        var fields: [Field] = []
        while !reader.isAtEnd {
            let tag = try reader.readVarint()
            let number = Int(tag >> 3)
            switch tag & 0x7 {
            case 0:
                fields.append(Field(number: number, value: .varint(try reader.readVarint())))
            case 1:
                try reader.skip(8)
            case 2:
                let length = try reader.readVarint()
                fields.append(Field(number: number, value: .bytes(try reader.take(Int(length)))))
            case 5:
                try reader.skip(4)
            default:
                throw CastError.malformedProtobuf
            }
        }
        return fields
    }

    private struct Reader {
        let bytes: [UInt8]
        var offset = 0

        var isAtEnd: Bool { offset >= bytes.count }

        mutating func readVarint() throws -> UInt64 {
            var result: UInt64 = 0
            for shift in stride(from: 0, to: 64, by: 7) {
                guard offset < bytes.count else { throw CastError.malformedProtobuf }
                let byte = bytes[offset]
                offset += 1
                result |= UInt64(byte & 0x7F) << shift
                if byte & 0x80 == 0 { return result }
            }
            throw CastError.malformedProtobuf
        }

        mutating func take(_ count: Int) throws -> [UInt8] {
            guard count >= 0, count <= bytes.count - offset else { throw CastError.malformedProtobuf }
            defer { offset += count }
            return Array(bytes[offset..<offset + count])
        }

        mutating func skip(_ count: Int) throws {
            _ = try take(count)
        }
    }
}
