// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import GoogleNestMini2

/// The Google Cast speaker view: pick a discovered speaker, set its volume, mute it.
/// It renders `NestController` state and forwards user actions; it owns no network code.
@MainActor
final class NestPanel: NSView {
    var onSelectReceiver: ((CastDiscovery.Receiver) -> Void)?
    var onVolume: ((Double) -> Void)?
    var onMute: ((Bool) -> Void)?
    var onMacAudio: ((Bool) -> Void)?

    private let speakers = NSPopUpButton(frame: .zero, pullsDown: false)
    private let title = NSTextField(labelWithString: NestProfile.manifest.identity.displayName)
    private let volume = NSSlider(value: 0, minValue: 0, maxValue: 100, target: nil, action: nil)
    private let mute = NSButton(checkboxWithTitle: "Mute", target: nil, action: nil)
    private let macAudio = NSButton(checkboxWithTitle: "Play Mac audio (24-bit FLAC)", target: nil, action: nil)
    private let status = NSTextField(wrappingLabelWithString: "")
    private var shownReceivers: [CastDiscovery.Receiver] = []

    init() {
        super.init(frame: .zero)
        build()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Renders the speaker list, volume and status. Controls the speaker has not confirmed stay disabled.
    func apply(_ nest: NestController) {
        applySpeakerList(nest)
        let hasReceivers = !nest.receivers.isEmpty
        for control in [speakers, volume, mute, macAudio] {
            control.isHidden = !hasReceivers
        }
        let connected = nest.isConnected
        volume.isEnabled = connected
        mute.isEnabled = connected
        if let level = nest.volume?.level { volume.doubleValue = level * 100 }
        mute.state = nest.volume?.muted == true ? .on : .off
        macAudio.isEnabled = connected || nest.macAudio != .off
        macAudio.state = nest.macAudio == .playing || nest.macAudio == .starting ? .on : .off
        status.stringValue = Self.statusText(for: nest)
    }

    private func build() {
        speakers.target = self
        speakers.action = #selector(speakerChosen(_:))
        volume.target = self
        volume.action = #selector(volumeMoved(_:))
        mute.target = self
        mute.action = #selector(muteToggled(_:))
        macAudio.target = self
        macAudio.action = #selector(macAudioToggled(_:))
        status.font = .systemFont(ofSize: 11)
        status.textColor = .secondaryLabelColor
        status.preferredMaxLayoutWidth = HUDViewController.popoverWidth - 32
        title.font = .systemFont(ofSize: 15, weight: .semibold)

        let stack = NSStackView(views: [title, speakers, volume, mute, macAudio, status])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            volume.widthAnchor.constraint(equalTo: stack.widthAnchor),
            speakers.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
    }

    private func applySpeakerList(_ nest: NestController) {
        guard nest.receivers != shownReceivers else { return }
        shownReceivers = nest.receivers
        speakers.removeAllItems()
        speakers.addItems(withTitles: nest.receivers.map(\.identity.friendlyName))
        speakers.isEnabled = !nest.receivers.isEmpty
        if let connected = nest.connectedReceiver, let index = nest.receivers.firstIndex(of: connected) {
            speakers.selectItem(at: index)
        }
    }

    private static func statusText(for nest: NestController) -> String {
        if nest.isBluetoothOutput && nest.receivers.isEmpty {
            return "Selected as the Mac’s Bluetooth audio output."
        }
        switch nest.macAudio {
        case .starting: return "Starting Mac audio…"
        case .playing: return "Playing Mac audio on \(nest.connectedReceiver?.identity.friendlyName ?? "speaker")."
        case .failed(let message): return message
        case .off: break
        }
        if nest.receivers.isEmpty { return "No Google Cast speaker found on this network." }
        switch nest.connection {
        case .disconnected: return "Choose a speaker to control it."
        case .connecting: return "Connecting…"
        case .connected(let name): return "Connected to \(name)."
        case .failed(let message): return message
        }
    }

    @objc private func speakerChosen(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard shownReceivers.indices.contains(index) else { return }
        onSelectReceiver?(shownReceivers[index])
    }

    @objc private func volumeMoved(_ sender: NSSlider) {
        onVolume?(sender.doubleValue / 100)
    }

    @objc private func muteToggled(_ sender: NSButton) {
        onMute?(sender.state == .on)
    }

    @objc private func macAudioToggled(_ sender: NSButton) {
        onMacAudio?(sender.state == .on)
    }
}
