// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import Foundation

enum SystemAudioError: Error, Equatable {
    case tapFailed(OSStatus)
    case formatUnavailable(OSStatus)
    case unsupportedFormat
    case aggregateFailed(OSStatus)
    case ioFailed(OSStatus)
}

/// Taps the Mac's whole system output with a CoreAudio process tap (macOS 14.2 or later) and delivers
/// interleaved Float32 stereo. The tap and its private aggregate device exist only between `open()` and `close()`.
/// macOS asks for System Audio Recording permission the first time the tap is created.
final class SystemAudioCapture {
    struct Format: Equatable {
        let sampleRate: Int
        let channels: Int
    }

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?

    /// Creates the tap and its aggregate device, and reports the format the tap delivers.
    func open() throws -> Format {
        let description = CATapDescription(stereoGlobalTapButExcludeProcesses: [])
        description.uuid = UUID()
        description.muteBehavior = .unmuted
        description.isPrivate = true
        var tap = AudioObjectID(kAudioObjectUnknown)
        let tapStatus = AudioHardwareCreateProcessTap(description, &tap)
        guard tapStatus == noErr else { throw SystemAudioError.tapFailed(tapStatus) }
        tapID = tap
        let format = try Self.tapFormat(tap)
        try createAggregate(tapUUID: description.uuid)
        return format
    }

    /// Starts delivering samples. `onSamples` runs on a CoreAudio thread and receives interleaved Float32.
    func start(onSamples: @escaping ([Float]) -> Void) throws {
        var proc: AudioDeviceIOProcID?
        let created = AudioDeviceCreateIOProcIDWithBlock(&proc, aggregateID, nil) { _, inputData, _, _, _ in
            onSamples(Self.interleavedSamples(inputData))
        }
        guard created == noErr, let proc else { throw SystemAudioError.ioFailed(created) }
        procID = proc
        let started = AudioDeviceStart(aggregateID, proc)
        guard started == noErr else { throw SystemAudioError.ioFailed(started) }
    }

    func close() {
        if let procID {
            AudioDeviceStop(aggregateID, procID)
            AudioDeviceDestroyIOProcID(aggregateID, procID)
            self.procID = nil
        }
        if aggregateID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = AudioObjectID(kAudioObjectUnknown)
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
    }

    private func createAggregate(tapUUID: UUID) throws {
        let description: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Plenum System Audio",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [
                [kAudioSubTapUIDKey: tapUUID.uuidString, kAudioSubTapDriftCompensationKey: true]
            ],
        ]
        var aggregate = AudioObjectID(kAudioObjectUnknown)
        let status = AudioHardwareCreateAggregateDevice(description as CFDictionary, &aggregate)
        guard status == noErr else { throw SystemAudioError.aggregateFailed(status) }
        aggregateID = aggregate
    }

    private static func tapFormat(_ tap: AudioObjectID) throws -> Format {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioTapPropertyFormat,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        var description = AudioStreamBasicDescription()
        var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        let status = AudioObjectGetPropertyData(tap, &address, 0, nil, &size, &description)
        guard status == noErr else { throw SystemAudioError.formatUnavailable(status) }
        let isFloat = description.mFormatFlags & kAudioFormatFlagIsFloat != 0
        guard description.mFormatID == kAudioFormatLinearPCM, isFloat, description.mBitsPerChannel == 32 else {
            throw SystemAudioError.unsupportedFormat
        }
        return Format(sampleRate: Int(description.mSampleRate), channels: Int(description.mChannelsPerFrame))
    }

    /// Interleaves a callback's buffers. CoreAudio gives either one interleaved buffer or one buffer per channel.
    private static func interleavedSamples(_ inputData: UnsafePointer<AudioBufferList>) -> [Float] {
        let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: inputData))
        guard let first = buffers.first, let firstData = first.mData else { return [] }
        if buffers.count == 1 {
            let count = Int(first.mDataByteSize) / MemoryLayout<Float>.size
            return Array(UnsafeBufferPointer(start: firstData.assumingMemoryBound(to: Float.self), count: count))
        }
        let frames = Int(first.mDataByteSize) / MemoryLayout<Float>.size
        var out = [Float](repeating: 0, count: frames * buffers.count)
        for (channel, buffer) in buffers.enumerated() {
            guard let data = buffer.mData else { continue }
            let samples = data.assumingMemoryBound(to: Float.self)
            for frame in 0..<frames {
                out[frame * buffers.count + channel] = samples[frame]
            }
        }
        return out
    }
}
