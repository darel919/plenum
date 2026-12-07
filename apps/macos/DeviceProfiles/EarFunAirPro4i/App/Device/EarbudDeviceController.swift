// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation
import IOBluetooth
import PlenumCore
import PlenumPlatform

/// The agent's source of truth for the earbuds: connection, last known state, and the transcript. It runs without
/// AppKit. Windows see a mirror through `EarbudController`, which forwards their commands here.
@MainActor
final class EarbudDeviceController {
    private(set) var connection: ConnectionState = .disconnected
    private(set) var state = EarbudState()
    private(set) var notice: String?
    private(set) var batteryLog: BatteryLog
    private(set) var lastEqualizer: EqualizerCurve?
    let transcript = Transcript()

    private let observers = ChangeObservers()

    private let history: BatteryHistoryStore
    private var link: RFCOMMConnection?
    private var session: EarbudSession?
    private var eventTask: Task<Void, Never>?
    private var pumpTask: Task<Void, Never>?

    /// Reads sent after connecting, in the order the popover needs them.
    static let initialReads: [Opcode] = [
        .firmwareRead, .batteryRead, .caseBatteryRead, .audioModeRead, .gameModeRead, .multipointRead,
        .qualityRead, .noiseModeRead, .noiseCancelModeRead, .ambientModeRead, .voicePromptVolumeRead,
        .autoOffRead, .volumeLimitRead, .findRead, .touchOffRead, .touchGesturesRead,
    ]

    init(history: BatteryHistoryStore = BatteryHistoryStore()) {
        self.history = history
        self.batteryLog = history.load()
    }

    var isConnected: Bool {
        if case .connected = connection { return true }
        return false
    }

    /// Registers a callback that runs on the main actor after any change the UI should show.
    /// Keep the token to remove the callback with `removeObserver`.
    @discardableResult
    func addObserver(_ observer: @escaping () -> Void) -> ChangeObservers.Token {
        observers.add(observer)
    }

    func removeObserver(_ token: ChangeObservers.Token) {
        observers.remove(token)
    }

    func connect() async {
        guard !isConnected, connection != .connecting else { return }
        guard let device = PairedEarbudFinder.chosenEarbud() else {
            connection = .failed(
                EarbudChoice.addressKey == nil
                    ? "Choose your earbuds in Plenum first."
                    : "Pair \(TW230Model.displayName) in System Settings first."
            )
            notifyChange()
            return
        }
        state = EarbudState()
        connection = .connecting
        notifyChange()
        let rfcomm = RFCOMMConnection(device: device, serialChannelID: TW230Model.serialChannelID)
        do {
            let (channel, incoming) = try await rfcomm.open()
            let session = EarbudSession(link: RFCOMMLink(channel: channel))
            link = rfcomm
            self.session = session
            startEventLoop(session)
            startPump(incoming, into: session)
            notice = nil
            connection = .connected(name: device.name ?? TW230Model.displayName)
            notifyChange()
            await refreshAll()
        } catch RFCOMMError.timedOut {
            connection = .failed("The earbuds did not answer. Reset their Bluetooth connection, then connect again.")
            notifyChange()
        } catch {
            connection = .failed("Could not open the serial channel (\(error)).")
            notifyChange()
        }
    }

    func disconnect() {
        pumpTask?.cancel()
        eventTask?.cancel()
        link?.close()
        link = nil
        let session = session
        self.session = nil
        Task { await session?.close(reason: "disconnected by user") }
        state = EarbudState()
        connection = .disconnected
        notifyChange()
    }

    func refreshAll() async {
        guard let session else { return }
        for opcode in Self.initialReads {
            _ = try? await session.read(opcode)
        }
    }

    /// Plans the command with the safety policy, updates the UI at once, then sends.
    func perform(_ commands: EarbudCommand...) {
        Task { await self.run(commands) }
    }

    func applyEqualizer(_ curve: EqualizerCurve) {
        lastEqualizer = curve
        perform(.equalizer(curve))
    }

    func run(_ commands: [EarbudCommand]) async {
        guard let session else {
            notice = "Connect the earbuds first."
            notifyChange()
            return
        }
        do {
            for command in commands {
                for step in try SafetyPolicy.plan(command, given: state) {
                    state = state.predicted(after: step)
                    notifyChange()
                    try await session.send(step)
                }
            }
            notice = nil
        } catch let error as SafetyError {
            notice = Self.message(for: error)
        } catch {
            notice = "Could not send the command (\(error))."
        }
        notifyChange()
    }

    static func message(for error: SafetyError) -> String {
        switch error {
        case .ldacIsActive: "Turn off LDAC before turning on two devices or game mode."
        case .playPauseWouldBeRemoved: "Keep at least one gesture on Play/Pause."
        }
    }

    private func notifyChange() {
        observers.notify()
    }

    private func startEventLoop(_ session: EarbudSession) {
        let events = session.events
        eventTask = Task { [weak self] in
            for await event in events {
                self?.handle(event)
            }
        }
    }

    private func startPump(_ incoming: AsyncStream<[UInt8]>, into session: EarbudSession) {
        pumpTask = Task { [weak self] in
            for await chunk in incoming {
                await session.receive(chunk)
            }
            await session.close(reason: "The earbuds closed the channel.")
            self?.handleLinkLost()
        }
    }

    private func handle(_ event: EarbudSession.Event) {
        switch event {
        case .frame(let frame, let direction):
            transcript.append(frame, direction: direction)
            if direction == .received, state.apply(frame) {
                recordBatteryIfNeeded()
            }
        case .readTimedOut(let code):
            transcript.note("No reply to \(String(code, radix: 16).leftPadded(to: 4)).")
        case .closed(let reason):
            transcript.note(reason)
        }
        notifyChange()
    }

    private func handleLinkLost() {
        guard isConnected else { return }
        eventTask?.cancel()
        pumpTask?.cancel()
        link?.close()
        link = nil
        session = nil
        state = EarbudState()
        connection = .failed("The earbuds disconnected. Reconnect when they are back in range.")
        notifyChange()
    }

    private func recordBatteryIfNeeded() {
        let sample = BatterySample(
            time: Date(), left: state.batteryLeft, right: state.batteryRight, caseLevel: state.caseBattery)
        guard sample.left != nil || sample.right != nil || sample.caseLevel != nil else { return }
        batteryLog.record(sample)
        history.save(batteryLog)
    }
}
