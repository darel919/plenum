// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i

/// Live TX/RX log, a read-all button, and snapshot and panic-revert for experiments.
/// It can only send reads and the writes the app already uses; there is no free-form write.
@MainActor
final class HexConsoleWindowController: NSWindowController {
    private let controller: EarbudController
    private let baselines = BaselineStore()
    private let logView: NSTextView
    private let statusLabel = NSTextField(labelWithString: "")
    private let advertisements = AdvertisementMonitor()

    init(controller: EarbudController) {
        self.controller = controller
        let scroll = NSTextView.scrollableTextView()
        logView = scroll.documentView as? NSTextView ?? NSTextView()
        logView.isEditable = false
        logView.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 420),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Hex Console · \(TW230Model.displayName)"
        super.init(window: window)
        controller.addObserver { [weak self] in self?.refresh() }

        let buttons = NSStackView(views: [
            NSButton(title: "Read All", target: self, action: #selector(readAll)),
            NSButton(title: "Snapshot Baseline", target: self, action: #selector(snapshot)),
            NSButton(title: "Panic Revert", target: self, action: #selector(panicRevert)),
            NSButton(title: "Watch Adverts", target: self, action: #selector(toggleAdverts)),
        ])
        advertisements.onAdvertisement = { [weak self] name, payload in
            self?.controller.transcript.note(
                "advert \(name): \(payload.map { String($0, radix: 16).leftPadded(to: 2) }.joined(separator: " "))")
        }
        buttons.spacing = 8
        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .secondaryLabelColor
        let column = NSStackView(views: [buttons, scroll, statusLabel])
        column.orientation = .vertical
        column.alignment = .leading
        column.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        column.translatesAutoresizingMaskIntoConstraints = false
        window.contentView = NSView()
        window.contentView?.addSubview(column)
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: window.contentView!.leadingAnchor),
            column.trailingAnchor.constraint(equalTo: window.contentView!.trailingAnchor),
            column.topAnchor.constraint(equalTo: window.contentView!.topAnchor),
            column.bottomAnchor.constraint(equalTo: window.contentView!.bottomAnchor),
            scroll.widthAnchor.constraint(equalTo: column.widthAnchor, constant: -24),
            scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 280),
        ])
        refresh()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func show() {
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }

    private func refresh() {
        logView.string = controller.transcript.lines.joined(separator: "\n")
        logView.scrollToEndOfDocument(nil)
        if let snapshot = baselines.load() {
            statusLabel.stringValue =
                "Baseline saved \(snapshot.capturedAt.formatted(date: .omitted, time: .shortened))."
        } else {
            statusLabel.stringValue = "No baseline yet. Snapshot before trying anything new."
        }
    }

    @objc private func readAll() {
        Task { await controller.refreshAll() }
    }

    @objc private func snapshot() {
        baselines.save(BaselineSnapshot(capturedAt: Date(), state: controller.state))
        refresh()
    }

    @objc private func toggleAdverts(_ sender: NSButton) {
        if advertisements.isListening {
            advertisements.stop()
            sender.title = "Watch Adverts"
        } else {
            advertisements.start()
            sender.title = "Stop Adverts"
        }
    }

    @objc private func panicRevert() {
        guard let snapshot = baselines.load() else {
            statusLabel.stringValue = "Take a baseline snapshot first."
            return
        }
        let commands = RestorePlan.commands(for: snapshot.state)
        Task { await controller.run(commands) }
    }
}
