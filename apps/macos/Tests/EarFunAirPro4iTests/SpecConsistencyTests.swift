// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation
import TestSupport
import Testing

@testable import EarFunAirPro4i

/// Keeps the Swift constants identical to DeviceProfiles/EarFunAirPro4i/spec.json, the spec both clients read.
struct SpecConsistencyTests {
    @Test func fastPairModelMatchesSpec() throws {
        let model = try #require(try Self.spec()["model"] as? [String: String])
        let modelID = EarFunProfile.fastPairModelID.map { String(format: "%02X", $0) }.joined()
        #expect(model["fastPairModelID"] == modelID)
    }

    @Test func identifiesBluetoothAudioName() {
        #expect(TW230Model.matchesBluetoothAudioOutput(name: "darel’s EarFun Air Pro 4i"))
        #expect(!TW230Model.matchesBluetoothAudioOutput(name: "Darrell’s Nest Mini 2"))
    }

    private static func spec() throws -> [String: Any] {
        try RepoFixtures.json("DeviceProfiles/EarFunAirPro4i/spec.json")
    }

    private static func code(_ value: Any?) -> UInt16? {
        (value as? String).flatMap { UInt16($0, radix: 16) }
    }

    @Test func opcodeAllowlistMatchesSpecCodes() throws {
        let commands = try #require(try Self.spec()["commands"] as? [String: [String: Any]])
        var readCodes = Set<UInt16>()
        var writeCodes = Set<UInt16>()
        for entry in commands.values {
            if let read = Self.code(entry["read"]) { readCodes.insert(read) }
            if let write = Self.code(entry["write"]) { writeCodes.insert(write) }
        }
        #expect(Set(Opcode.allCases.filter(\.isRead).map(\.rawValue)) == readCodes)
        #expect(Set(Opcode.allCases.filter { !$0.isRead }.map(\.rawValue)) == writeCodes)
    }

    @Test func neverSendCodesAreNotOpcodes() throws {
        let neverSend = try #require(try Self.spec()["neverSend"] as? [[String: String]])
        let allowed = Set(Opcode.allCases.map(\.rawValue))
        for entry in neverSend {
            #expect(!allowed.contains(Self.code(entry["code"]) ?? 0), "\(entry["code"] ?? "")")
        }
    }

    @Test func valueEnumsMatchSpecTables() throws {
        let values = try #require(try Self.spec()["values"] as? [String: [String: Any]])
        let specNoise = Set((values["noiseMode"] ?? [:]).values.compactMap { $0 as? Int })
        #expect(specNoise == Set(NoiseMode.allCases.map { Int($0.rawValue) }))
        #expect(values["noiseMode"]?["anc"] as? Int == Int(NoiseMode.anc.rawValue))
        #expect(values["noiseCancelMode"]?["balance"] as? Int == Int(CancelMode.balanced.rawValue))
        #expect(values["noiseCancelMode"]?["default"] as? Int == Int(CancelMode.standard.rawValue))
        #expect(values["ambientMode"]?["natural"] as? Int == Int(AmbientMode.natural.rawValue))
        #expect(values["volumeLimit"]?["50"] as? Int == Int(VolumeLimit.decibels50.rawValue))
        #expect(values["autoOff"]?["never"] as? Int == Int(AutoOffTimer.never.rawValue))
        #expect(values["voicePromptVolume"]?["100"] as? Int == Int(VoicePromptVolume.full.rawValue))
        #expect(values["voicePromptVolume"]?["0"] as? Int == Int(VoicePromptVolume.mute.rawValue))
    }

    @Test func switchBytesMatchSpec() throws {
        let spec = try Self.spec()
        #expect((spec["switch"] as? [String: Int])?["on"] == Int(Switch.on))
        #expect((spec["switch"] as? [String: Int])?["off"] == Int(Switch.off))
    }

    @Test func equalizerTablesMatchSpec() throws {
        let eq = try #require(try Self.spec()["equalizer"] as? [String: Any])
        #expect(eq["bandsHz"] as? [Double] == EqualizerCurve.bandsHz)
        #expect(eq["q"] as? Double == EqualizerCurve.q)
        #expect(eq["gainPositions"] as? [Double] == EqualizerCurve.gainPositionsDb)
        #expect(eq["masterGainByPeakDb"] as? [Double] == EqualizerCurve.masterGainByPeakDb)
        #expect(eq["gainScale"] as? Int == 60)
    }

    @Test func touchActionsMatchSpec() throws {
        let touch = try #require(try Self.spec()["touch"] as? [String: Any])
        let actions = try #require(touch["actions"] as? [String: Int])
        #expect(Set(actions.keys) == Set(TouchAction.allCases.map(\.label)))
        for action in TouchAction.allCases {
            #expect(actions[action.label] == Int(action.rawValue), "\(action.label)")
        }
        let offered = try #require(touch["offered"] as? [String: [String]])
        let gestures: [(String, TouchGesture)] = [
            ("single", .single), ("double", .double), ("triple", .triple), ("hold", .hold),
        ]
        for (name, gesture) in gestures {
            #expect(offered[name] == TouchAction.offered(for: gesture).map(\.label), "\(name)")
        }
    }

    @Test func capabilitiesMatchTW230ProfileEntry() throws {
        let capabilities = try #require(try Self.spec()["capabilities"] as? [String: Bool])
        #expect(capabilities["mic"] == false)
        #expect(capabilities["spatialAudio"] == false)
        #expect(capabilities["ldac"] == true)
    }
}
