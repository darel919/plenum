// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i

/// The 2x2 Control Center grid: game mode, LDAC, two devices (multipoint) and find.
@MainActor
final class BentoGridView: NSView {
    enum Feature: CaseIterable {
        case gameMode, ldac, multipoint, find
    }

    var onToggle: ((Feature, Bool) -> Void)?
    private let tiles: [Feature: NSButton] = {
        var tiles: [Feature: NSButton] = [:]
        for feature in Feature.allCases {
            let tile = NSButton(title: "", target: nil, action: nil)
            tile.isBordered = false
            tile.setButtonType(.toggle)
            tile.wantsLayer = true
            tile.layer?.cornerRadius = 12
            tile.layer?.cornerCurve = .continuous
            tile.imagePosition = .imageLeading
            tile.alignment = .left
            tile.translatesAutoresizingMaskIntoConstraints = false
            tile.heightAnchor.constraint(equalToConstant: 52).isActive = true
            tiles[feature] = tile
        }
        return tiles
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        for feature in Feature.allCases {
            tiles[feature]?.tag = Feature.allCases.firstIndex(of: feature) ?? 0
            tiles[feature]?.target = self
            tiles[feature]?.action = #selector(tilePressed(_:))
        }
        let top = NSStackView(views: [tiles[.gameMode]!, tiles[.ldac]!])
        let bottom = NSStackView(views: [tiles[.multipoint]!, tiles[.find]!])
        for row in [top, bottom] {
            row.distribution = .fillEqually
            row.spacing = 8
        }
        let grid = NSStackView(views: [top, bottom])
        grid.orientation = .vertical
        grid.spacing = 8
        grid.translatesAutoresizingMaskIntoConstraints = false
        addSubview(grid)
        NSLayoutConstraint.activate([
            grid.leadingAnchor.constraint(equalTo: leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: trailingAnchor),
            grid.topAnchor.constraint(equalTo: topAnchor),
            grid.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func apply(state: EarbudState) {
        setTile(.gameMode, title: "Game Mode", detail: "50 ms latency", symbol: "gamecontroller", on: state.gameMode)
        setTile(
            .ldac, title: "LDAC Hi-Res", detail: state.ldac == true ? "High-res on" : "Single host",
            symbol: "hifispeaker", on: state.ldac)
        setTile(
            .multipoint, title: "Two Devices", detail: "Multipoint", symbol: "laptopcomputer.and.iphone",
            on: state.multipoint)
        setTile(
            .find, title: "Find Earbuds", detail: state.ringing?.isEmpty == false ? "Ringing" : "Play a chirp",
            symbol: "magnifyingglass", on: state.ringing.map { !$0.isEmpty })
    }

    private func setTile(_ feature: Feature, title: String, detail: String, symbol: String, on: Bool?) {
        guard let tile = tiles[feature] else { return }
        let text = NSMutableAttributedString(
            string: title + "\n", attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold)])
        text.append(
            NSAttributedString(
                string: on == nil ? "Unavailable" : detail,
                attributes: [.font: NSFont.systemFont(ofSize: 10), .foregroundColor: NSColor.secondaryLabelColor]))
        tile.attributedTitle = text
        tile.image = NSImage(systemSymbolName: symbol, accessibilityDescription: title)
        tile.isEnabled = on != nil
        tile.state = on == true ? .on : .off
        tile.layer?.backgroundColor =
            (on == true ? NSColor.controlAccentColor.withAlphaComponent(0.25) : NSColor.quaternarySystemFill).cgColor
    }

    @objc private func tilePressed(_ sender: NSButton) {
        Motion.click()
        let feature = Feature.allCases[sender.tag]
        onToggle?(feature, sender.state == .on)
    }
}
