// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import PlenumCore

extension EarbudState {
    /// Applies one frame from the earbuds. Only read opcodes change state, so
    /// echoes of writes and unknown frames are ignored. Returns true when a field changed.
    @discardableResult
    public mutating func apply(_ frame: EFFrame) -> Bool {
        guard let opcode = Opcode(rawValue: frame.command), opcode.isRead else { return false }
        let before = self
        decode(opcode, frame.payload)
        return before != self
    }

    private mutating func decode(_ opcode: Opcode, _ payload: [UInt8]) {
        switch opcode {
        case .firmwareRead: firmware = Self.firmwareText(payload) ?? firmware
        case .batteryRead:
            batteryLeft = Self.percent(payload, 0)
            batteryRight = Self.percent(payload, 1)
        case .caseBatteryRead: caseBattery = Self.percent(payload, 0)
        case .audioModeRead: codec = payload.first.map(AudioCodec.init(byte:))
        case .gameModeRead: gameMode = Self.switchValue(payload, 0)
        case .multipointRead: multipoint = Self.switchValue(payload, 0)
        case .findRead: ringing = Self.earbudSet(payload) { $0 == 1 } ?? ringing
        case .touchOffRead: touchOff = Self.earbudSet(payload) { $0 == 1 } ?? touchOff
        case .touchGesturesRead: touchMap = (try? TouchMap(payload: payload)) ?? touchMap
        case .noiseModeRead: noise = payload.first.flatMap(NoiseMode.init(rawValue:))
        case .qualityRead: qualityBits = payload.first
        case .voicePromptVolumeRead: voicePrompt = payload.first.flatMap(VoicePromptVolume.init(rawValue:))
        case .autoOffRead: autoOff = payload.first.flatMap(AutoOffTimer.init(rawValue:))
        case .ambientModeRead: ambient = payload.first.flatMap(AmbientMode.init(rawValue:))
        case .noiseCancelModeRead: cancelMode = payload.first.flatMap(CancelMode.init(rawValue:))
        case .volumeLimitRead: volumeLimit = payload.first.flatMap(VolumeLimit.init(rawValue:))
        default: break
        }
    }

    /// Firmware is ASCII text on this model. Anything else is shown as dotted numbers.
    static func firmwareText(_ payload: [UInt8]) -> String? {
        guard !payload.isEmpty else { return nil }
        let printable = payload.allSatisfy { (0x20...0x7E).contains($0) }
        return printable
            ? String(decoding: payload, as: UTF8.self)
            : payload.map { String($0) }.joined(separator: ".")
    }

    static func percent(_ payload: [UInt8], _ index: Int) -> Int? {
        guard payload.indices.contains(index), payload[index] <= 100 else { return nil }
        return Int(payload[index])
    }

    static func switchValue(_ payload: [UInt8], _ index: Int) -> Bool? {
        guard payload.indices.contains(index) else { return nil }
        return payload[index] == Switch.on
    }

    /// Two bytes, one per earbud. Returns nil if the payload is too short to say.
    static func earbudSet(_ payload: [UInt8], matching: (UInt8) -> Bool) -> Set<Earbud>? {
        guard payload.count >= Earbud.allCases.count else { return nil }
        return Set(Earbud.allCases.filter { matching(payload[$0.rawValue]) })
    }
}
