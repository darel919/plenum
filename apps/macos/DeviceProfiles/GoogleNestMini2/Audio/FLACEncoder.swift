// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

/// A FLAC stream encoder for a live source. Every subframe is VERBATIM, so the output is lossless
/// and valid FLAC but not compressed. On a LAN that costs bandwidth, not quality.
public struct FLACEncoder: Sendable {
    public let sampleRate: Int
    public let channels: Int
    public let bitsPerSample: Int
    public let blockSize: Int
    private var frameNumber = 0

    public init(sampleRate: Int, channels: Int, bitsPerSample: Int, blockSize: Int = 4096) throws {
        guard (1...2).contains(channels) else { throw FLACError.unsupportedChannels(channels) }
        guard bitsPerSample == 16 || bitsPerSample == 24 else { throw FLACError.unsupportedBitDepth(bitsPerSample) }
        guard (1...0xFFFFF).contains(sampleRate) else { throw FLACError.unsupportedSampleRate(sampleRate) }
        guard (16...0xFFFF).contains(blockSize) else { throw FLACError.unsupportedBlockSize(blockSize) }
        self.sampleRate = sampleRate
        self.channels = channels
        self.bitsPerSample = bitsPerSample
        self.blockSize = blockSize
    }

    /// The `fLaC` marker and the STREAMINFO block. Send once, before the first frame.
    /// The MD5 and total-sample fields are zero, which FLAC defines as "not recorded".
    public func streamHeader() -> [UInt8] {
        var info = BitWriter()
        info.write(UInt64(blockSize), bits: 16)
        info.write(UInt64(blockSize), bits: 16)
        info.write(0, bits: 24)
        info.write(0, bits: 24)
        info.write(UInt64(sampleRate), bits: 20)
        info.write(UInt64(channels - 1), bits: 3)
        info.write(UInt64(bitsPerSample - 1), bits: 5)
        info.write(0, bits: 36)
        var block = info.bytes
        block += [UInt8](repeating: 0, count: 16)
        let lastBlockType: UInt8 = 0x80
        let length = block.count
        return Array("fLaC".utf8) + [
            lastBlockType, UInt8(length >> 16), UInt8(length >> 8 & 0xFF), UInt8(length & 0xFF),
        ] + block
    }

    /// One frame from interleaved samples. `samples` must hold exactly `blockSize * channels` values,
    /// each inside the signed range of `bitsPerSample`.
    public mutating func encodeFrame(_ samples: [Int32]) throws -> [UInt8] {
        guard samples.count == blockSize * channels else { throw FLACError.wrongFrameLength(samples.count) }
        var frame = BitWriter()
        writeHeader(into: &frame)
        let header = frame.bytes
        frame.writeByte(FLACChecksum.crc8(header))
        writeVerbatimSubframes(samples, into: &frame)
        frame.alignToByte()
        let body = frame.bytes
        frameNumber += 1
        return body + FLACChecksum.crc16Bytes(body)
    }

    private func writeHeader(into writer: inout BitWriter) {
        writer.write(0x3FFE, bits: 14)
        writer.write(0, bits: 2)
        let (blockCode, extraBytes) = blockSizeCode()
        writer.write(UInt64(blockCode), bits: 4)
        writer.write(0, bits: 4)
        writer.write(channels == 1 ? 0 : 1, bits: 4)
        writer.write(bitsPerSample == 24 ? 0b110 : 0b100, bits: 3)
        writer.write(0, bits: 1)
        writer.writeBytes(FLACChecksum.codedNumber(frameNumber))
        writer.writeBytes(extraBytes)
    }

    /// Block sizes 4096 use a fixed code; other sizes carry `blockSize - 1` after the header.
    private func blockSizeCode() -> (code: Int, extra: [UInt8]) {
        if blockSize == 4096 { return (0b1100, []) }
        if blockSize <= 256 { return (0b0110, [UInt8(blockSize - 1)]) }
        return (0b0111, [UInt8((blockSize - 1) >> 8), UInt8((blockSize - 1) & 0xFF)])
    }

    private func writeVerbatimSubframes(_ samples: [Int32], into writer: inout BitWriter) {
        let mask: UInt64 = (1 << UInt64(bitsPerSample)) - 1
        for channel in 0..<channels {
            writer.write(0b0000_0010, bits: 8)
            for index in 0..<blockSize {
                let value = samples[index * channels + channel]
                writer.write(UInt64(bitPattern: Int64(value)) & mask, bits: bitsPerSample)
            }
        }
    }
}

public enum FLACError: Error, Equatable {
    case unsupportedChannels(Int)
    case unsupportedBitDepth(Int)
    case unsupportedSampleRate(Int)
    case unsupportedBlockSize(Int)
    case wrongFrameLength(Int)
}
