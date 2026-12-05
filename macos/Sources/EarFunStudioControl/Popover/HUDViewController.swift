// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunCore

/// The popover's content: header, noise capsule, bento grid, then the three drawers.
/// It owns no device logic; it renders the controller's state and forwards user actions.
@MainActor
final class HUDViewController: NSViewController {
    static let width: CGFloat = 320

    var onLayoutChange: (() -> Void)?

    private let controller: EarbudController
    private let host: HostFeatures
    private let header = HeaderView()
    private let noise = NoiseCapsuleView()
    private let bento = BentoGridView()
    private let equalizer: EqualizerPanel
    private let touch = TouchPanel()
    private let device: DevicePanel
    private let noticeLabel = NSTextField(wrappingLabelWithString: "")
    private let connectButton = NSButton(title: "Connect", target: nil, action: nil)
    private var sections: [DisclosureSection] = []

    init(controller: EarbudController, host: HostFeatures, openConsole: @escaping () -> Void) {
        self.controller = controller
        self.host = host
        equalizer = EqualizerPanel(initial: controller.lastEqualizer) { curve in
            controller.applyEqualizer(curve)
        }
        device = DevicePanel(controller: controller, host: host, openConsole: openConsole)
        super.init(nibName: nil, bundle: nil)
        controller.addObserver { [weak self] in self?.refresh() }
        wireActions()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func loadView() {
        let sectionViews: [(String, NSView)] = [
            ("Equalizer", equalizer), ("Touch Gestures", touch), ("Device", device),
        ]
        sections = sectionViews.map { title, body in
            let section = DisclosureSection(title: title, body: body)
            section.onLayoutChange = { [weak self] in self?.onLayoutChange?() }
            return section
        }
        connectButton.target = self
        connectButton.action = #selector(connectPressed)
        noticeLabel.font = .systemFont(ofSize: 11)
        noticeLabel.textColor = .systemOrange
        noticeLabel.preferredMaxLayoutWidth = Self.width - 32

        let stack = NSStackView(views: [header, noise, bento] + sections + [connectButton, noticeLabel])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        stack.translatesAutoresizingMaskIntoConstraints = false
        for view in [noise, bento] + sections {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -32).isActive = true
        }

        let glass = NSGlassEffectView()
        glass.cornerRadius = 16
        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            content.widthAnchor.constraint(equalToConstant: Self.width),
        ])
        glass.contentView = content
        view = glass
        refresh()
    }

    /// Renders the controller's state into every control.
    func refresh() {
        guard isViewLoaded else { return }
        let state = controller.state
        header.apply(state: state, connection: controller.connection)
        noise.apply(state: state)
        bento.apply(state: state)
        equalizer.apply(state: state, lastCurve: controller.lastEqualizer)
        touch.apply(state: state)
        device.apply(state: state)
        connectButton.isHidden = controller.isConnected || controller.connection == .connecting
        connectButton.isEnabled = controller.connection != .connecting
        noticeLabel.stringValue = controller.notice ?? ""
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
}
