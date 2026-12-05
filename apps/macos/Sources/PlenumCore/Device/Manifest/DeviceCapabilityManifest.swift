// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// PRD §2.1: what a device driver declares to the UI and audio routers. The HUD shows only the
/// controls declared here, and workarounds live in `quirks` rather than in view code.
public struct DeviceCapabilityManifest: Codable, Equatable, Sendable {
    public var identity: Identity
    public var telemetrySchema: TelemetrySchema
    public var controlModules: ControlModules
    public var audioPipeline: AudioPipeline
    public var quirks: [HardwareQuirk]

    public init(
        identity: Identity,
        telemetrySchema: TelemetrySchema,
        controlModules: ControlModules,
        audioPipeline: AudioPipeline,
        quirks: [HardwareQuirk]
    ) {
        self.identity = identity
        self.telemetrySchema = telemetrySchema
        self.controlModules = controlModules
        self.audioPipeline = audioPipeline
        self.quirks = quirks
    }

    public func has(_ quirk: HardwareQuirk) -> Bool {
        quirks.contains(quirk)
    }
}

extension DeviceCapabilityManifest {
    public struct Identity: Codable, Equatable, Sendable {
        public var deviceID: String
        public var displayName: String
        public var modelCode: String
        public var transportType: TransportType

        public init(deviceID: String, displayName: String, modelCode: String, transportType: TransportType) {
            self.deviceID = deviceID
            self.displayName = displayName
            self.modelCode = modelCode
            self.transportType = transportType
        }
    }

    public enum TransportType: String, Codable, Sendable {
        case bluetoothDual
        case googleCast
        case castStereoPair
    }

    public struct TelemetrySchema: Codable, Equatable, Sendable {
        public var metrics: [TelemetryMetric]

        public init(metrics: [TelemetryMetric]) {
            self.metrics = metrics
        }
    }

    public enum TelemetryMetric: String, Codable, Sendable {
        case leftBattery, rightBattery, caseBattery, wifiSignalDbm, activeCodec, sampleRateHz
    }

    public struct ControlModules: Codable, Equatable, Sendable {
        public var noiseControlModes: [String]
        public var eqBands: Int
        public var dspToggles: [String]
        public var gestureSlots: Int
        public var castRoutingOptions: [String]

        public init(
            noiseControlModes: [String], eqBands: Int, dspToggles: [String],
            gestureSlots: Int, castRoutingOptions: [String]
        ) {
            self.noiseControlModes = noiseControlModes
            self.eqBands = eqBands
            self.dspToggles = dspToggles
            self.gestureSlots = gestureSlots
            self.castRoutingOptions = castRoutingOptions
        }
    }

    public struct AudioPipeline: Codable, Equatable, Sendable {
        public var nativeCodecs: [String]
        public var supports51AggregateHRTF: Bool
        public var supportsWidebandMSBC: Bool
        public var supportsLosslessCastFLAC: Bool

        public init(
            nativeCodecs: [String], supports51AggregateHRTF: Bool,
            supportsWidebandMSBC: Bool, supportsLosslessCastFLAC: Bool
        ) {
            self.nativeCodecs = nativeCodecs
            self.supports51AggregateHRTF = supports51AggregateHRTF
            self.supportsWidebandMSBC = supportsWidebandMSBC
            self.supportsLosslessCastFLAC = supportsLosslessCastFLAC
        }
    }
}

/// Hardware workarounds a driver declares. Decoding an unknown name fails, so a typo in the
/// canonical JSON cannot silently drop a workaround.
public enum HardwareQuirk: String, Codable, Sendable, CaseIterable {
    case ldacDisablesMultipoint
    case macOsBlocksNativeLdac
    case hfpDropsToMono
    case noNativeMacOsCastAudio
    case gen2OnlyStereoPairing
}
