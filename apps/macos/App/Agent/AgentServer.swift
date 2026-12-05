// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Darwin
import Foundation
import PlenumCore

/// The agent's side of the window link. It accepts windows on the local socket, applies their requests to the
/// earbud controller and audio duties, and sends every window the state after each change. Each window gets only
/// the transcript lines it has not seen.
@MainActor
final class AgentServer {
    private struct Subscriber {
        let peer: LinePeer
        var sentTranscript = 0
    }

    private let controller: EarbudDeviceController
    private let audio: AgentAudio
    private let socketPath: String
    private var listener: Int32 = -1
    private var acceptSource: DispatchSourceRead?
    private var subscribers: [Subscriber] = []
    private var changeToken: ChangeObservers.Token?

    init(controller: EarbudDeviceController, audio: AgentAudio, socketPath: String) {
        self.controller = controller
        self.audio = audio
        self.socketPath = socketPath
    }

    func start() throws {
        listener = try AgentSocket.listen(at: socketPath)
        let source = DispatchSource.makeReadSource(fileDescriptor: listener, queue: .main)
        source.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.acceptWindow() } }
        source.resume()
        acceptSource = source
        changeToken = controller.addObserver { [weak self] in self?.broadcast() }
    }

    private func acceptWindow() {
        let fd = Darwin.accept(listener, nil, nil)
        guard fd >= 0 else { return }
        AgentSocket.ignoreBrokenPipe(fd)
        let peer = LinePeer(
            fd: fd,
            onLine: { [weak self] in self?.handle($0) },
            onClose: { [weak self] in self?.windowClosed() }
        )
        peer.start()
        var subscriber = Subscriber(peer: peer)
        push(to: &subscriber)
        subscribers.append(subscriber)
    }

    /// The mic check belongs to a window. When that window goes, the check ends with it.
    private func windowClosed() {
        audio.setRoutingSuspended(false)
    }

    private func broadcast() {
        subscribers.removeAll { !$0.peer.isOpen }
        for index in subscribers.indices {
            push(to: &subscribers[index])
        }
    }

    private func push(to subscriber: inout Subscriber) {
        let transcript = controller.transcript
        subscriber.peer.send(
            AgentUpdate(
                connection: controller.connection,
                state: controller.state,
                notice: controller.notice,
                lastEqualizer: controller.lastEqualizer,
                smartMicEnabled: audio.smartMicEnabled,
                ldacAutoEnabled: audio.ldacAutoEnabled,
                hybridDeskMic: audio.hybridDeskMic,
                micNotice: audio.micNotice,
                transcript: transcript.lines(after: subscriber.sentTranscript)
            ))
        subscriber.sentTranscript = transcript.appendedCount
    }

    private func handle(_ line: Data) {
        guard let request = try? JSONDecoder().decode(AgentRequest.self, from: line) else { return }
        switch request {
        case .connect:
            Task { await controller.connect() }
        case .refreshAll:
            Task { await controller.refreshAll() }
        case .perform(let commands):
            Task { await controller.run(commands) }
        case .applyEqualizer(let curve):
            controller.applyEqualizer(curve)
        case .setSmartMic, .setLDACAuto, .setHybridDeskMic:
            handleAudioSwitch(request)
        case .setRoutingSuspended(let suspended):
            audio.setRoutingSuspended(suspended)
        }
    }

    /// These switches change state the window shows, and the controller does not see them, so every window is
    /// sent an update here.
    private func handleAudioSwitch(_ request: AgentRequest) {
        switch request {
        case .setSmartMic(let enabled):
            audio.setSmartMic(enabled)
        case .setLDACAuto(let enabled):
            audio.setLDACAuto(enabled)
        case .setHybridDeskMic(let enabled):
            audio.setHybridDeskMic(enabled)
        default:
            return
        }
        broadcast()
    }
}
