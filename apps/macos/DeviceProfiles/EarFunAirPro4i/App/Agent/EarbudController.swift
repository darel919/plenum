// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import Foundation
import PlenumCore
import PlenumPlatform

/// The window's view of the earbuds. The agent owns the earbud link, so this class holds no link. It mirrors the
/// agent's state and forwards each request. The API matches what the views need, so the views do not know the
/// earbuds live in another process.
@MainActor
final class EarbudController {
    private(set) var connection: ConnectionState = .disconnected
    private(set) var state = EarbudState()
    private(set) var notice: String?
    private(set) var lastEqualizer: EqualizerCurve?
    /// The Mac-side switches the agent runs while the window is closed. They show in the device panel.
    private(set) var smartMicEnabled = false
    private(set) var ldacAutoEnabled = false
    private(set) var hybridDeskMic = false
    /// Why the last hybrid desk mic change failed, if it did.
    private(set) var micNotice: String?
    /// Mirrors the agent's transcript. Each update brings the lines added since the last one.
    let transcript = Transcript()

    private let observers = ChangeObservers()
    private var agent: LinePeer?
    private var attaching: Task<Void, Never>?

    var isConnected: Bool {
        if case .connected = connection { return true }
        return false
    }

    /// Connects to the agent, starting it when it is not running. Call once at launch.
    func start() {
        Task { await ensureAgent() }
    }

    @discardableResult
    func addObserver(_ observer: @escaping () -> Void) -> ChangeObservers.Token {
        observers.add(observer)
    }

    func removeObserver(_ token: ChangeObservers.Token) {
        observers.remove(token)
    }

    func connect() async {
        send(.connect)
    }

    func refreshAll() async {
        send(.refreshAll)
    }

    func perform(_ commands: EarbudCommand...) {
        send(.perform(commands))
    }

    func run(_ commands: [EarbudCommand]) async {
        send(.perform(commands))
    }

    /// Shows the curve at once, so the equalizer does not snap back while the agent answers.
    func applyEqualizer(_ curve: EqualizerCurve) {
        lastEqualizer = curve
        observers.notify()
        send(.applyEqualizer(curve))
    }

    func setSmartMic(_ enabled: Bool) {
        send(.setSmartMic(enabled))
    }

    func setLDACAuto(_ enabled: Bool) {
        send(.setLDACAuto(enabled))
    }

    func setHybridDeskMic(_ enabled: Bool) {
        send(.setHybridDeskMic(enabled))
    }

    /// The mic check pauses smart call switching in the agent, so the check does not look like a call.
    func setRoutingSuspended(_ suspended: Bool) {
        send(.setRoutingSuspended(suspended))
    }

    func setMenuBarVisible(_ visible: Bool) {
        if visible {
            send(.setMenuBarVisible(true))
        } else {
            agent?.send(AgentRequest.setMenuBarVisible(false))
        }
    }

    private func send(_ request: AgentRequest) {
        Task {
            await ensureAgent()
            agent?.send(request)
        }
    }

    /// Opens one connection at a time. A caller that arrives while one is opening waits for that attempt.
    private func ensureAgent() async {
        if agent != nil { return }
        if let attaching {
            await attaching.value
            return
        }
        let attempt = Task { await attach() }
        attaching = attempt
        await attempt.value
        attaching = nil
    }

    private func attach() async {
        do {
            let fd = try await AgentLauncher.connect()
            let peer = LinePeer(
                fd: fd,
                onLine: { [weak self] in self?.receive($0) },
                onClose: { [weak self] in self?.agentClosed() }
            )
            peer.start()
            agent = peer
        } catch {
            connection = .failed("Could not start the Plenum agent.")
            observers.notify()
        }
    }

    private func receive(_ line: Data) {
        guard let update = try? JSONDecoder().decode(AgentUpdate.self, from: line) else { return }
        connection = update.connection
        state = update.state
        notice = update.notice
        lastEqualizer = update.lastEqualizer
        smartMicEnabled = update.smartMicEnabled
        ldacAutoEnabled = update.ldacAutoEnabled
        hybridDeskMic = update.hybridDeskMic
        micNotice = update.micNotice
        transcript.appendRemote(update.transcript)
        observers.notify()
    }

    /// The next request starts the agent again, so the window only has to show the link is down.
    private func agentClosed() {
        agent = nil
        connection = .disconnected
        observers.notify()
    }
}
