// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i

/// Off / Ambient / ANC capsule with a spring-animated selection pill, plus the sub-mode menu
/// for the selected mode (cancelling profile for ANC, natural or standard for Ambient).
@MainActor
final class NoiseCapsuleView: NSView {
    var onSelectMode: ((NoiseMode) -> Void)?
    var onSelectCancel: ((CancelMode) -> Void)?
    var onSelectAmbient: ((AmbientMode) -> Void)?

    private let pill = CALayer()
    private let segments: [(NoiseMode, NSButton)]
    private let subModeMenu = NSPopUpButton(frame: .zero, pullsDown: false)
    private var currentMode: NoiseMode?

    private static let cancelOptions: [(String, CancelMode)] = [
        ("Standard", .standard), ("Balanced", .balanced), ("Wind", .wind), ("Adaptive", .adaptive),
    ]
    private static let ambientOptions: [(String, AmbientMode)] = [("Standard", .standard), ("Natural", .natural)]

    override init(frame frameRect: NSRect) {
        segments = [
            (.off, NSButton(title: "Off", target: nil, action: nil)),
            (.ambient, NSButton(title: "Ambient", target: nil, action: nil)),
            (.anc, NSButton(title: "ANC", target: nil, action: nil)),
        ]
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 14
        layer?.cornerCurve = .continuous
        layer?.backgroundColor = NSColor.quaternarySystemFill.cgColor
        pill.cornerRadius = 11
        pill.cornerCurve = .continuous
        pill.backgroundColor = NSColor.controlAccentColor.cgColor
        layer?.addSublayer(pill)
        setAccessibilityLabel("Noise control")
        setAccessibilityRole(.radioGroup)

        for (index, (_, button)) in segments.enumerated() {
            button.tag = index
            button.setButtonType(.momentaryChange)
            button.isBordered = false
            button.font = .systemFont(ofSize: 12, weight: .medium)
            button.target = self
            button.action = #selector(segmentPressed(_:))
        }
        let row = NSStackView(views: segments.map(\.1))
        row.distribution = .fillEqually
        row.spacing = 0
        row.heightAnchor.constraint(equalToConstant: 30).isActive = true

        subModeMenu.controlSize = .small
        subModeMenu.font = .systemFont(ofSize: 11)
        subModeMenu.target = self
        subModeMenu.action = #selector(subModeChanged(_:))

        let column = NSStackView(views: [row, subModeMenu])
        column.orientation = .vertical
        column.alignment = .centerX
        column.spacing = 6
        column.edgeInsets = NSEdgeInsets(top: 3, left: 3, bottom: 6, right: 3)
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            column.topAnchor.constraint(equalTo: topAnchor),
            column.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.widthAnchor.constraint(equalTo: column.widthAnchor, constant: -6),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layout() {
        super.layout()
        let segmentWidth = (bounds.width - 6) / CGFloat(segments.count)
        pill.bounds = CGRect(x: 0, y: 0, width: segmentWidth - 4, height: 26)
        pill.position = CGPoint(x: pillX(for: currentMode), y: pill.position.y)
        pill.position.y = bounds.height - 3 - 15
    }

    func apply(state: EarbudState) {
        let mode = state.noise
        if mode != currentMode {
            currentMode = mode
            Motion.spring(pill, toPosition: CGPoint(x: pillX(for: mode), y: bounds.height - 18))
        }
        for (segment, button) in segments {
            button.contentTintColor = segment == mode ? .white : .labelColor
            button.state = segment == mode ? .on : .off
        }
        configureSubModes(mode: mode, state: state)
    }

    private func configureSubModes(mode: NoiseMode?, state: EarbudState) {
        subModeMenu.removeAllItems()
        switch mode {
        case .anc?:
            subModeMenu.addItems(withTitles: Self.cancelOptions.map(\.0))
            subModeMenu.selectItem(at: Self.cancelOptions.firstIndex { $0.1 == state.cancelMode } ?? 0)
            subModeMenu.isHidden = false
        case .ambient?:
            subModeMenu.addItems(withTitles: Self.ambientOptions.map(\.0))
            subModeMenu.selectItem(at: Self.ambientOptions.firstIndex { $0.1 == state.ambient } ?? 0)
            subModeMenu.isHidden = false
        default:
            subModeMenu.isHidden = true
        }
    }

    private func pillX(for mode: NoiseMode?) -> CGFloat {
        let index = segments.firstIndex { $0.0 == mode } ?? 0
        let segmentWidth = (bounds.width - 6) / CGFloat(segments.count)
        return 3 + segmentWidth * (CGFloat(index) + 0.5)
    }

    @objc private func segmentPressed(_ sender: NSButton) {
        Motion.click()
        onSelectMode?(segments[sender.tag].0)
    }

    @objc private func subModeChanged(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        switch currentMode {
        case .anc?: onSelectCancel?(Self.cancelOptions[index].1)
        case .ambient?: onSelectAmbient?(Self.ambientOptions[index].1)
        default: break
        }
    }
}
