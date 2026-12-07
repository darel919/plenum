// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumPlatform

/// The agent's message to a window, sent after every change. `transcript` holds only the lines that window
/// has not seen yet, so the wire carries each line once.
struct AgentUpdate: Codable {
    var connection: ConnectionState
    var state: EarbudState
    var notice: String?
    var lastEqualizer: EqualizerCurve?
    var smartMicEnabled: Bool
    var ldacAutoEnabled: Bool
    var hybridDeskMic: Bool
    var micNotice: String?
    var transcript: [String]
}

/// A window's request to the agent. Each request is one line of JSON. The agent answers with an update, so
/// requests carry no reply.
enum AgentRequest: Codable {
    case connect
    case refreshAll
    case perform([EarbudCommand])
    case applyEqualizer(EqualizerCurve)
    case setSmartMic(Bool)
    case setLDACAuto(Bool)
    case setHybridDeskMic(Bool)
    case setRoutingSuspended(Bool)
    case setMenuBarVisible(Bool)
    case connectBluetooth
    case setupBluetooth
}
