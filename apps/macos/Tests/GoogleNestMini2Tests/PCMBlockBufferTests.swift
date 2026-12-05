// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import Testing

@testable import GoogleNestMini2

struct PCMBlockBufferTests {
    @Test func mapsFullScaleAndClipsOutOfRange() {
        #expect(PCMBlockBuffer.int24(0) == 0)
        #expect(PCMBlockBuffer.int24(1) == 8_388_607)
        #expect(PCMBlockBuffer.int24(-1) == -8_388_607)
        #expect(PCMBlockBuffer.int24(3) == 8_388_607)
        #expect(PCMBlockBuffer.int24(-3) == -8_388_607)
        #expect(PCMBlockBuffer.int24(.nan) == 0)
    }

    @Test func emitsOnlyCompleteBlocksAndKeepsTheRest() {
        var buffer = PCMBlockBuffer(channels: 2, blockFrames: 2)
        let first = buffer.append([0, 0, 0.5, -0.5, 1, 1])
        #expect(first == [[0, 0, PCMBlockBuffer.int24(0.5), PCMBlockBuffer.int24(-0.5)]])
        let second = buffer.append([0, 0])
        #expect(second == [[PCMBlockBuffer.int24(1), PCMBlockBuffer.int24(1), 0, 0]])
    }

    @Test func doesNotSplitAFrameAcrossCalls() {
        var buffer = PCMBlockBuffer(channels: 2, blockFrames: 2)
        #expect(buffer.append([0.1, 0.2, 0.3]).isEmpty)
        let blocks = buffer.append([0.4, 0.5, 0.6, 0.7])
        #expect(blocks.count == 1)
        #expect(blocks[0].count == 4)
        #expect(blocks[0][0] == PCMBlockBuffer.int24(0.1))
        #expect(blocks[0][1] == PCMBlockBuffer.int24(0.2))
        #expect(blocks[0][2] == PCMBlockBuffer.int24(0.3))
    }
}
