// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// One Google Cast V2 `CastMessage` (cast_channel.proto). Every message names its sender, its
/// receiver and a namespace; the payload is JSON text for every namespace this app uses.
public struct CastMessage: Equatable, Sendable {
    public enum Payload: Equatable, Sendable {
        case utf8(String)
        case binary([UInt8])
    }

    public var sourceID: String
    public var destinationID: String
    public var namespace: String
    public var payload: Payload

    public init(sourceID: String, destinationID: String, namespace: String, payload: Payload) {
        self.sourceID = sourceID
        self.destinationID = destinationID
        self.namespace = namespace
        self.payload = payload
    }

    /// Protobuf body without the 4-byte length prefix. Field 1 is always CASTV2_1_0 (value 0).
    public func encodedBody() -> [UInt8] {
        var out = ProtobufWire.encodeVarintField(1, 0)
        out += ProtobufWire.encodeBytesField(2, Array(sourceID.utf8))
        out += ProtobufWire.encodeBytesField(3, Array(destinationID.utf8))
        out += ProtobufWire.encodeBytesField(4, Array(namespace.utf8))
        switch payload {
        case .utf8(let text):
            out += ProtobufWire.encodeVarintField(5, 0)
            out += ProtobufWire.encodeBytesField(6, Array(text.utf8))
        case .binary(let bytes):
            out += ProtobufWire.encodeVarintField(5, 1)
            out += ProtobufWire.encodeBytesField(7, bytes)
        }
        return out
    }

    public static func decodeBody(_ body: [UInt8]) throws -> CastMessage {
        var fields: [Int: ProtobufWire.Value] = [:]
        for field in try ProtobufWire.decode(body) {
            fields[field.number] = field.value
        }
        guard case .varint(let version)? = fields[1], version == 0 else {
            throw CastError.unsupportedProtocolVersion
        }
        let sourceID = try requiredString(fields, 2)
        let destinationID = try requiredString(fields, 3)
        let namespace = try requiredString(fields, 4)
        guard case .varint(let payloadType)? = fields[5] else { throw CastError.missingField(5) }
        let payload: Payload
        switch payloadType {
        case 0: payload = .utf8(try requiredString(fields, 6))
        case 1: payload = .binary(try requiredBytes(fields, 7))
        default: throw CastError.malformedProtobuf
        }
        return CastMessage(sourceID: sourceID, destinationID: destinationID, namespace: namespace, payload: payload)
    }

    private static func requiredBytes(_ fields: [Int: ProtobufWire.Value], _ number: Int) throws -> [UInt8] {
        guard case .bytes(let bytes)? = fields[number] else { throw CastError.missingField(number) }
        return bytes
    }

    private static func requiredString(_ fields: [Int: ProtobufWire.Value], _ number: Int) throws -> String {
        let bytes = try requiredBytes(fields, number)
        guard let text = String(validating: bytes, as: UTF8.self) else { throw CastError.malformedProtobuf }
        return text
    }
}

public enum CastError: Error, Equatable {
    case malformedProtobuf
    case missingField(Int)
    case unsupportedProtocolVersion
    case frameTooLarge(Int)
}
