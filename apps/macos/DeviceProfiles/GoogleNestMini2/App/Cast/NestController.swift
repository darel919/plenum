// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio
import Foundation
import GoogleNestMini2
import PlenumCore
import PlenumPlatform

/// The Mac's audio playback to the speaker, as the panel shows it.
enum MacAudioPlayback: Equatable {
    case off
    case starting
    case playing
    case failed(String)
}

/// The app's Google Cast speaker state: which receivers are on the network, which one is open,
/// its last reported volume, and whether the Mac's audio is playing on it. The panel reads these
/// and calls the methods below.
@MainActor
final class NestController {
    private(set) var receivers: [CastDiscovery.Receiver] = []
    private(set) var connection: ConnectionState = .disconnected
    private(set) var connectedReceiver: CastDiscovery.Receiver?
    private(set) var volume: CastVolume?
    private(set) var macAudio: MacAudioPlayback = .off
    private(set) var isBluetoothOutput = false

    private let discovery = CastDiscovery()
    private let streamer = SystemAudioStreamer()
    private var session: CastSession?
    private var playingApp: CastApplicationSession?
    private var defaultOutputListener: AudioPropertyListener?
    private var observedBluetoothOutputName: String?
    private let observers = ChangeObservers()

    init() {
        discovery.onChange = { [weak self] receivers in
            self?.receivers = receivers
            self?.notifyChange()
        }
    }

    var isConnected: Bool {
        if case .connected = connection { return true }
        return false
    }

    @discardableResult
    func addObserver(_ observer: @escaping () -> Void) -> ChangeObservers.Token {
        observers.add(observer)
    }

    func removeObserver(_ token: ChangeObservers.Token) {
        observers.remove(token)
    }

    func startDiscovery() {
        if defaultOutputListener == nil {
            defaultOutputListener = AudioPropertyListener(
                object: AudioObjectID(kAudioObjectSystemObject),
                selector: kAudioHardwarePropertyDefaultOutputDevice
            ) { [weak self] in
                self?.defaultOutputDidChange()
            }
        }
        defaultOutputDidChange()
        discovery.start()
    }

    /// Stops browsing and route observation. The last receiver list stays between window opens.
    func stopDiscovery() {
        discovery.stop()
        defaultOutputListener = nil
    }

    func connect(to receiver: CastDiscovery.Receiver) async {
        disconnect()
        connection = .connecting
        connectedReceiver = receiver
        notifyChange()
        let session = CastSession(endpoint: receiver.endpoint)
        session.onVolume = { [weak self] volume in
            self?.volume = volume
            self?.notifyChange()
        }
        session.onEnd = { [weak self, weak session] in
            self?.sessionEnded(session)
        }
        self.session = session
        do {
            try await session.start()
            connection = .connected(name: receiver.identity.friendlyName)
        } catch {
            session.close()
            self.session = nil
            connection = .failed("Could not reach \(receiver.identity.friendlyName).")
        }
        notifyChange()
    }

    func disconnect() {
        stopMacAudio()
        session?.close()
        session = nil
        connection = .disconnected
        connectedReceiver = nil
        volume = nil
    }

    /// Sets the level optimistically: the slider shows the new value before the receiver confirms.
    func setVolume(_ level: Double) {
        volume = CastVolume(level: min(max(level, 0), 1), muted: volume?.muted)
        notifyChange()
        try? session?.setVolume(level)
    }

    func setMuted(_ muted: Bool) {
        volume = CastVolume(level: volume?.level, muted: muted)
        notifyChange()
        try? session?.setMuted(muted)
    }

    /// Captures the Mac's system audio, serves it as 24-bit FLAC on the LAN, and has the speaker play it.
    func setMacAudioPlayback(_ on: Bool) async {
        guard on else {
            stopMacAudio()
            notifyChange()
            return
        }
        guard let session, isConnected else {
            macAudio = .failed("Connect a speaker first.")
            notifyChange()
            return
        }
        macAudio = .starting
        notifyChange()
        do {
            let url = try await streamer.start()
            let app = try await session.launchMediaReceiver()
            guard self.session === session else {
                streamer.stop()
                return
            }
            try session.connect(to: app)
            try session.load(contentURL: url.absoluteString, contentType: "audio/flac", into: app)
            playingApp = app
            macAudio = .playing
        } catch {
            streamer.stop()
            macAudio = .failed("Mac audio could not start: \(error.localizedDescription)")
        }
        notifyChange()
    }

    private func stopMacAudio() {
        if let app = playingApp { try? session?.stop(app) }
        streamer.stop()
        playingApp = nil
        macAudio = .off
    }

    /// Ignores a session that was already replaced or closed, so a late end cannot drop a newer one.
    private func sessionEnded(_ ended: CastSession?) {
        guard let ended, session === ended else { return }
        stopMacAudio()
        session = nil
        connection = .failed("\(connectedReceiver?.identity.friendlyName ?? "Speaker") disconnected.")
        notifyChange()
    }

    private func notifyChange() {
        observers.notify()
    }

    private func defaultOutputDidChange() {
        let name = AudioDevices.defaultBluetoothOutputName()
        let isNestOutput = name.map(NestProfile.matchesBluetoothAudioOutput(name:)) ?? false
        guard name != observedBluetoothOutputName || isNestOutput != isBluetoothOutput else { return }
        observedBluetoothOutputName = name
        isBluetoothOutput = isNestOutput
        notifyChange()
    }
}
