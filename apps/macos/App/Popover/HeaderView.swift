// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i

/// Top of the HUD: left, right and case battery rings, the codec in use, and the connection line.
@MainActor
final class HeaderView: NSView {
    private let left = BatteryRingView(caption: "Left")
    private let right = BatteryRingView(caption: "Right")
    private let caseRing = BatteryRingView(caption: "Case")
    private let rings = NSStackView()
    private let codecPill = NSTextField(labelWithString: "")
    private let statusLabel = NSTextField(labelWithString: "")

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        for ring in [left, right, caseRing] { rings.addArrangedSubview(ring) }
        rings.spacing = 12
        rings.distribution = .fillEqually

        codecPill.font = .systemFont(ofSize: 11, weight: .medium)
        codecPill.alignment = .center
        codecPill.wantsLayer = true
        codecPill.layer?.cornerRadius = 9
        codecPill.layer?.cornerCurve = .continuous
        codecPill.layer?.backgroundColor = NSColor.quaternarySystemFill.cgColor

        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.lineBreakMode = .byTruncatingTail

        let title = NSTextField(labelWithString: TW230Model.displayName)
        title.font = .systemFont(ofSize: 13, weight: .semibold)

        let column = NSStackView(views: [title, rings, codecPill, statusLabel])
        column.orientation = .vertical
        column.alignment = .centerX
        column.spacing = 8
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            column.topAnchor.constraint(equalTo: topAnchor),
            column.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func apply(state: EarbudState, connection: ConnectionState) {
        let connected: Bool
        if case .connected = connection {
            connected = true
        } else {
            connected = false
        }
        rings.isHidden = !connected
        codecPill.isHidden = !connected
        left.setPercent(state.batteryLeft)
        right.setPercent(state.batteryRight)
        caseRing.setPercent(state.caseBattery)
        codecPill.stringValue = state.codec.map { "Codec · \($0.label)" } ?? "Codec · —"
        statusLabel.stringValue = Self.statusText(connection)
    }

    private static func statusText(_ connection: ConnectionState) -> String {
        switch connection {
        case .disconnected: "Not connected"
        case .connecting: "Connecting…"
        case .connected(let name): "Connected to \(name)"
        case .failed(let message): message
        }
    }
}
