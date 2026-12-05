// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i
import PlenumCore

/// The earbud part of the HUD: battery header, noise, tiles, equalizer, touch and device rows, and a footer
/// with the connect button and the earbud chooser. It renders `EarbudController` state and forwards user actions.
@MainActor
final class EarbudPopoverSurface: DevicePopoverSurface {
    let device: any DeviceDriver

    var isCurrentAudioOutput: Bool {
        AudioDevices.defaultBluetoothOutputName().map(TW230Model.matchesBluetoothAudioOutput(name:)) ?? false
    }

    var hasActiveSession: Bool { controller.isConnected || controller.connection == .connecting }

    private let controller: EarbudController
    private let header = HeaderView()
    private let noise = NoiseCapsuleView()
    private let bento = BentoGridView()
    private let equalizer: EqualizerPanel
    private let touch = TouchPanel()
    private let devicePanel: DevicePanel
    private let equalizerSection: DisclosureSection
    private let touchSection: DisclosureSection
    private let deviceSection: DisclosureSection
    private let connectButton = NSButton(title: "Connect", target: nil, action: nil)
    private let changeButton = NSButton(title: "Change Earbuds…", target: nil, action: nil)
    private let noticeLabel = NSTextField(wrappingLabelWithString: "")
    private let chooser = EarbudChooserView()
    private var showingChooser = false
    private var observerToken: ChangeObservers.Token?

    private lazy var connectFooter: NSStackView = {
        let buttons = NSStackView(views: [self.connectButton, self.changeButton])
        let column = NSStackView(views: [buttons, self.noticeLabel, self.chooser])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 8
        return column
    }()

    var sections: [(section: HUDSection, view: NSView)] {
        [
            (section: .battery, view: header),
            (section: .noise, view: noise),
            (section: .bento, view: bento),
            (section: .equalizer, view: equalizerSection),
            (section: .touch, view: touchSection),
            (section: .device, view: deviceSection),
        ]
    }

    var selectedOnlyViews: [NSView] { [connectFooter] }

    func isSectionAvailable(_ section: HUDSection) -> Bool {
        section == .battery || controller.isConnected
    }

    init(controller: EarbudController, host: HostFeatures, openConsole: @escaping () -> Void) {
        self.controller = controller
        device = controller
        equalizer = EqualizerPanel(initial: controller.lastEqualizer) { curve in
            controller.applyEqualizer(curve)
        }
        devicePanel = DevicePanel(controller: controller, host: host, openConsole: openConsole)
        equalizerSection = DisclosureSection(title: "Equalizer", body: equalizer)
        touchSection = DisclosureSection(title: "Touch Gestures", body: touch)
        deviceSection = DisclosureSection(title: "Device", body: devicePanel)

        connectButton.target = self
        connectButton.action = #selector(connectPressed)
        changeButton.target = self
        changeButton.action = #selector(changePressed)
        chooser.onChoose = { [weak self] in self?.chose() }
        noticeLabel.font = .systemFont(ofSize: 11)
        noticeLabel.textColor = .systemOrange
        noticeLabel.preferredMaxLayoutWidth = HUDViewController.popoverWidth - 32
        wireActions()
    }

    func bind(onChange: @escaping () -> Void, onLayoutChange: @escaping () -> Void) {
        observerToken = controller.addObserver(onChange)
        for section in [equalizerSection, touchSection, deviceSection] {
            section.onLayoutChange = onLayoutChange
        }
    }

    func unbind() {
        devicePanel.stopMicCheck()
        guard let token = observerToken else { return }
        controller.removeObserver(token)
        observerToken = nil
    }

    func refresh() {
        if !controller.isConnected { devicePanel.stopMicCheck() }
        let state = controller.state
        header.apply(state: state, connection: controller.connection)
        noise.apply(state: state)
        bento.apply(state: state)
        equalizer.apply(state: state, lastCurve: controller.lastEqualizer)
        touch.apply(state: state)
        devicePanel.apply(state: state)
        noticeLabel.stringValue = controller.notice ?? ""

        let needsChoice = EarbudChoice.addressKey == nil
        connectButton.isHidden = needsChoice || controller.isConnected || controller.connection == .connecting
        connectButton.isEnabled = controller.connection != .connecting
        changeButton.isHidden = needsChoice
        setChooserVisible(needsChoice || showingChooser)
    }

    /// The list is rebuilt when it appears, so it always shows the devices paired now.
    private func setChooserVisible(_ visible: Bool) {
        if visible && chooser.isHidden {
            chooser.reload()
        }
        chooser.isHidden = !visible
    }

    private func wireActions() {
        let controller = self.controller
        noise.onSelectMode = { mode in controller.perform(.setNoise(mode)) }
        noise.onSelectCancel = { mode in controller.perform(.setCancelMode(mode)) }
        noise.onSelectAmbient = { mode in controller.perform(.setAmbient(mode)) }
        bento.onToggle = { feature, on in
            switch feature {
            case .gameMode: controller.perform(.setGameMode(on))
            case .multipoint: controller.perform(.setMultipoint(on))
            case .ldac: controller.perform(.setLDAC(on, base: controller.state.qualityBits ?? 0))
            case .find: controller.perform(.setFind(on ? [.left, .right] : []))
            }
        }
        touch.onMapChange = { map in controller.perform(.setTouchMap(map)) }
        touch.onTouchOff = { off in controller.perform(.setTouchOff(off)) }
    }

    @objc private func connectPressed() {
        Task { await controller.connect() }
    }

    @objc private func changePressed() {
        showingChooser.toggle()
        refresh()
    }

    /// The user picked earbuds, so the chooser closes and the link opens to them.
    private func chose() {
        showingChooser = false
        refresh()
        Task { await controller.connect() }
    }
}
