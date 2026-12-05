// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i

/// Voice prompt, volume limit, auto power-off and power-off on the earbuds, plus the Mac-side
/// switches for the hybrid desk mic, the 5.1 aggregate, profile switching and LDAC dongles.
@MainActor
final class DevicePanel: NSView {
    private let controller: EarbudController
    private let host: HostFeatures
    private let voicePrompt = NSPopUpButton(frame: .zero, pullsDown: false)
    private let volumeLimit = NSPopUpButton(frame: .zero, pullsDown: false)
    private let autoOff = NSPopUpButton(frame: .zero, pullsDown: false)
    private let hybridMic = NSButton(
        checkboxWithTitle: "Hybrid desk mic (keeps stereo playback)", target: nil, action: nil)
    private let smartCall = NSButton(
        checkboxWithTitle: "Use the earbuds' mic for calls", target: nil, action: nil)
    private let spatial = NSButton(checkboxWithTitle: "5.1 spatial aggregate device", target: nil, action: nil)
    private let automation = NSButton(
        checkboxWithTitle: "Switch settings for the frontmost app", target: nil, action: nil)
    private let autoLDAC = NSButton(checkboxWithTitle: "Turn on LDAC for USB-C dongles", target: nil, action: nil)
    private let micStatus = NSTextField(labelWithString: "")
    private let micCheckButton = NSButton(title: "Start mic check", target: nil, action: nil)
    private let micLevel = NSTextField(labelWithString: "")
    private let meter = MicLevelMeter()
    private let profileFields = NSStackView()

    private static let voiceLabels = ["0%", "25%", "50%", "75%", "100%"]
    private static let limitLabels = ["Off", "90 dB", "80 dB", "70 dB", "60 dB", "50 dB"]
    private static let autoOffLabels = ["5 min", "10 min", "30 min", "60 min", "2 hours", "Never"]

    init(controller: EarbudController, host: HostFeatures, openConsole: @escaping () -> Void) {
        self.controller = controller
        self.host = host
        super.init(frame: .zero)
        voicePrompt.addItems(withTitles: Self.voiceLabels)
        volumeLimit.addItems(withTitles: Self.limitLabels)
        autoOff.addItems(withTitles: Self.autoOffLabels)
        voicePrompt.target = self
        voicePrompt.action = #selector(voiceChanged)
        volumeLimit.target = self
        volumeLimit.action = #selector(limitChanged)
        autoOff.target = self
        autoOff.action = #selector(autoOffChanged)
        for (button, action) in [
            (hybridMic, #selector(hybridChanged)), (spatial, #selector(spatialChanged)),
            (smartCall, #selector(smartCallChanged)),
            (automation, #selector(automationChanged)), (autoLDAC, #selector(autoLDACChanged)),
        ] {
            button.target = self
            button.action = action
        }
        micStatus.font = .systemFont(ofSize: 10)
        micStatus.textColor = .secondaryLabelColor
        micLevel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        micCheckButton.target = self
        micCheckButton.action = #selector(toggleMicCheck)
        meter.onLevel = { [weak self] level in
            self?.micLevel.stringValue = level <= -120 ? "" : String(format: "%.0f dBFS", level)
        }
        let consoleButton = NSButton(title: "Hex Console…", target: nil, action: nil)
        consoleButton.target = self
        consoleButton.action = #selector(consolePressed)
        self.openConsole = openConsole
        let powerOff = NSButton(title: "Power Off Earbuds…", target: self, action: #selector(powerOffPressed))

        buildProfileFields()
        let column = NSStackView(views: [
            profileFields,
            row("Voice prompts", voicePrompt),
            row("Volume limit", volumeLimit),
            row("Auto power-off", autoOff),
            powerOff,
            hybridMic, smartCall, spatial, automation, autoLDAC,
            micStatus,
            NSStackView(views: [micCheckButton, micLevel]),
            consoleButton,
        ])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 8
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            column.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            column.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private var openConsole: () -> Void = {}

    func stopMicCheck() {
        guard meter.isRunning else { return }
        meter.stop()
        controller.setRoutingSuspended(false)
    }

    func apply(state: EarbudState) {
        voicePrompt.isEnabled = state.voicePrompt != nil
        volumeLimit.isEnabled = state.volumeLimit != nil
        autoOff.isEnabled = state.autoOff != nil
        state.voicePrompt.flatMap { VoicePromptVolume.allCases.firstIndex(of: $0) }.map {
            voicePrompt.selectItem(at: $0)
        }
        state.volumeLimit.flatMap { VolumeLimit.allCases.firstIndex(of: $0) }.map { volumeLimit.selectItem(at: $0) }
        state.autoOff.flatMap { AutoOffTimer.allCases.firstIndex(of: $0) }.map { autoOff.selectItem(at: $0) }
        hybridMic.state = controller.hybridDeskMic ? .on : .off
        smartCall.state = controller.smartMicEnabled ? .on : .off
        spatial.state = host.spatial.isActive ? .on : .off
        automation.state = host.automation.isEnabled ? .on : .off
        autoLDAC.state = controller.ldacAutoEnabled ? .on : .off
        micStatus.stringValue = controller.micNotice ?? host.voice.earbudsInputStatus() ?? ""
    }

    /// One row per profile: its name and the apps that trigger it, comma separated. Return saves.
    private func buildProfileFields() {
        profileFields.orientation = .vertical
        profileFields.alignment = .leading
        profileFields.spacing = 4
        let heading = NSTextField(labelWithString: "Apps that switch settings (press Return to save)")
        heading.font = .systemFont(ofSize: 10)
        heading.textColor = .secondaryLabelColor
        profileFields.addArrangedSubview(heading)
        for profile in host.profiles.profiles {
            let field = NSTextField(string: profile.bundleIdentifiers.joined(separator: ", "))
            field.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
            field.identifier = NSUserInterfaceItemIdentifier(profile.id.uuidString)
            field.placeholderString = "com.example.app"
            field.target = self
            field.action = #selector(profileEdited(_:))
            field.widthAnchor.constraint(equalToConstant: 260).isActive = true
            profileFields.addArrangedSubview(row(profile.name, field))
        }
    }

    @objc private func profileEdited(_ sender: NSTextField) {
        guard let identifier = sender.identifier?.rawValue, let id = UUID(uuidString: identifier) else { return }
        host.profiles.setBundleIdentifiers(sender.stringValue, for: id)
    }

    private func row(_ title: String, _ control: NSView) -> NSStackView {
        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 12)
        let stack = NSStackView(views: [label, control])
        stack.spacing = 8
        return stack
    }

    @objc private func voiceChanged() {
        controller.perform(.setVoicePrompt(VoicePromptVolume.allCases[voicePrompt.indexOfSelectedItem]))
    }

    @objc private func limitChanged() {
        controller.perform(.setVolumeLimit(VolumeLimit.allCases[volumeLimit.indexOfSelectedItem]))
    }

    @objc private func autoOffChanged() {
        controller.perform(.setAutoOff(AutoOffTimer.allCases[autoOff.indexOfSelectedItem]))
    }

    @objc private func powerOffPressed() {
        let alert = NSAlert()
        alert.messageText = "Power off the earbuds?"
        alert.informativeText = "You will need to turn them back on by opening the case or pressing a button."
        alert.addButton(withTitle: "Power Off")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        controller.perform(.powerOff)
    }

    @objc private func hybridChanged() {
        controller.setHybridDeskMic(hybridMic.state == .on)
    }

    @objc private func smartCallChanged() {
        controller.setSmartMic(smartCall.state == .on)
    }

    @objc private func spatialChanged() {
        showError(host.spatial.setActive(spatial.state == .on))
    }

    @objc private func automationChanged() {
        host.automation.setEnabled(automation.state == .on)
    }

    @objc private func autoLDACChanged() {
        controller.setLDACAuto(autoLDAC.state == .on)
    }

    /// Only runs while the earbuds are not the input, so playback stays on AAC.
    @objc private func toggleMicCheck() {
        if meter.isRunning {
            meter.stop()
            controller.setRoutingSuspended(false)
            micCheckButton.title = "Start mic check"
            return
        }
        if EarbudChoice.isChosenAudioDevice(uid: AudioDevices.defaultDevice(input: true).flatMap(AudioDevices.uid)) {
            micStatus.stringValue = "Turn on hybrid desk mic first, so the earbuds stay on stereo playback."
            return
        }
        controller.setRoutingSuspended(true)
        do {
            try meter.start()
            micCheckButton.title = "Stop mic check"
        } catch {
            controller.setRoutingSuspended(false)
            micStatus.stringValue = "The microphone is not available (\(error.localizedDescription))."
        }
    }

    @objc private func consolePressed() {
        openConsole()
    }

    private func showError(_ message: String?) {
        guard let message else { return }
        micStatus.stringValue = message
    }
}
