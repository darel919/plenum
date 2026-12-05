// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

public struct FastPairBattery: Equatable, Sendable {
    public enum Indication: Equatable, Sendable {
        case show
        case hide
    }

    public let indication: Indication
    public let left: Int?
    public let right: Int?
    public let caseLevel: Int?

    public init?(serviceData: [UInt8]) {
        guard serviceData.count >= 2, serviceData[0] == 0 else { return nil }
        var position = 1
        var foundFilter = false
        while position < serviceData.count {
            let header = serviceData[position]
            let length = Int(header >> 4)
            let type = header & 0x0f
            position += 1
            guard position + length <= serviceData.count else { return nil }
            if type == 0 || type == 2 {
                guard position == 2, length > 0 else { return nil }
                foundFilter = true
            } else if foundFilter && (type == 3 || type == 4) {
                guard length == 3 else { return nil }
                let values = serviceData[position..<(position + length)].map { Int($0 & 0x7f) }
                guard values.allSatisfy({ $0 <= 100 || $0 == 127 }) else { return nil }
                indication = type == 3 ? .show : .hide
                left = values[0] == 127 ? nil : values[0]
                right = values[1] == 127 ? nil : values[1]
                caseLevel = values[2] == 127 ? nil : values[2]
                return
            }
            position += length
        }
        return nil
    }
}
