// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio

/// Thin reads and writes over the CoreAudio property API used by the audio managers.
public enum AudioDevices {
    private static let system = AudioObjectID(kAudioObjectSystemObject)

    public static func all() -> [AudioDeviceID] {
        var address = address(kAudioHardwarePropertyDevices)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr else { return [] }
        var ids = [AudioDeviceID](repeating: 0, count: Int(size) / MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(system, &address, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    public static func defaultDevice(input: Bool) -> AudioDeviceID? {
        scalar(system, input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice)
    }

    @discardableResult
    public static func setDefaultDevice(_ device: AudioDeviceID, input: Bool) -> Bool {
        var address = address(
            input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice)
        var value = device
        let status = AudioObjectSetPropertyData(
            system, &address, 0, nil, UInt32(MemoryLayout<AudioDeviceID>.size), &value)
        return status == noErr
    }

    public static func name(_ device: AudioDeviceID) -> String? {
        string(device, kAudioObjectPropertyName)
    }

    public static func defaultBluetoothOutputName() -> String? {
        guard let device = defaultDevice(input: false),
            transportType(device) == kAudioDeviceTransportTypeBluetooth
        else { return nil }
        return name(device)
    }

    public static func uid(_ device: AudioDeviceID) -> String? {
        string(device, kAudioDevicePropertyDeviceUID)
    }

    public static func transportType(_ device: AudioDeviceID) -> UInt32? {
        scalar(device, kAudioDevicePropertyTransportType)
    }

    public static func sampleRate(_ device: AudioDeviceID) -> Double? {
        scalar(device, kAudioDevicePropertyNominalSampleRate)
    }

    public static func hasStreams(_ device: AudioDeviceID, input: Bool) -> Bool {
        var address = address(
            kAudioDevicePropertyStreams, scope: input ? kAudioObjectPropertyScopeInput : kAudioObjectPropertyScopeOutput
        )
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr && size > 0
    }

    public static func builtInInput() -> AudioDeviceID? {
        all().first { device in
            hasStreams(device, input: true) && transportType(device) == kAudioDeviceTransportTypeBuiltIn
        }
    }

    /// Whether any process is capturing from or playing to the device.
    public static func isRunningSomewhere(_ device: AudioDeviceID) -> Bool {
        let value: UInt32? = scalar(device, kAudioDevicePropertyDeviceIsRunningSomewhere)
        return value == 1
    }

    public static func address(
        _ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }

    /// Reads into raw storage sized for `T`. Writing through a pointer to `T?` puts the bytes beside the Optional
    /// tag instead of into the value, so the read can come back nil even when CoreAudio succeeded.
    private static func scalar<T>(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> T? {
        var address = address(selector)
        var size = UInt32(MemoryLayout<T>.size)
        let storage = UnsafeMutableRawPointer.allocate(
            byteCount: MemoryLayout<T>.size, alignment: MemoryLayout<T>.alignment)
        defer { storage.deallocate() }
        guard AudioObjectGetPropertyData(object, &address, 0, nil, &size, storage) == noErr else { return nil }
        return storage.load(as: T.self)
    }

    private static func string(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var address = address(selector)
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = withUnsafeMutablePointer(to: &value) { pointer in
            AudioObjectGetPropertyData(object, &address, 0, nil, &size, pointer)
        }
        guard status == noErr, let value else { return nil }
        return value.takeRetainedValue() as String
    }
}
