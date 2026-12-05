// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

/// A circular gauge with the percentage in the middle and a caption underneath.
@MainActor
final class BatteryRingView: NSView {
    private let track = CAShapeLayer()
    private let progress = CAShapeLayer()
    private let valueLabel = NSTextField(labelWithString: "—")

    init(caption: String) {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(track)
        layer?.addSublayer(progress)
        track.fillColor = nil
        track.lineWidth = 3
        track.strokeColor = NSColor.quaternarySystemFill.cgColor
        progress.fillColor = nil
        progress.lineWidth = 3
        progress.lineCap = .round
        progress.strokeColor = NSColor.controlAccentColor.cgColor

        valueLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        valueLabel.alignment = .center
        let captionLabel = NSTextField(labelWithString: caption)
        captionLabel.font = .systemFont(ofSize: 10)
        captionLabel.textColor = .secondaryLabelColor
        captionLabel.alignment = .center

        let stack = NSStackView(views: [valueLabel, captionLabel])
        stack.orientation = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        setAccessibilityElement(true)
        setAccessibilityRole(.levelIndicator)
        setAccessibilityLabel(caption)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: 58),
            heightAnchor.constraint(equalToConstant: 58),
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layout() {
        super.layout()
        let inset = bounds.insetBy(dx: 3, dy: 3)
        let path = CGMutablePath()
        path.addArc(
            center: CGPoint(x: inset.midX, y: inset.midY),
            radius: min(inset.width, inset.height) / 2,
            startAngle: .pi / 2, endAngle: .pi / 2 - 2 * .pi, clockwise: true
        )
        track.frame = bounds
        progress.frame = bounds
        track.path = path
        progress.path = path
    }

    func setPercent(_ percent: Int?) {
        let clamped = percent.map { min(max($0, 0), 100) }
        progress.strokeEnd = CGFloat(clamped ?? 0) / 100
        valueLabel.stringValue = clamped.map { "\($0)%" } ?? "—"
        setAccessibilityValue(valueLabel.stringValue)
    }
}
