// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunCore

/// Ten band sliders on the device's 21 steps, a live response curve, flat, and AutoEQ import.
/// Changes are sent after the slider settles, so a drag makes one short burst of frames.
@MainActor
final class EqualizerPanel: NSView {
    private let onApply: (EqualizerCurve) -> Void
    private let sliders: [NSSlider] = EqualizerCurve.bandsHz.map { _ in
        let slider = NSSlider(value: 10, minValue: 0, maxValue: 20, target: nil, action: nil)
        slider.isVertical = true
        slider.numberOfTickMarks = 21
        slider.allowsTickMarkValuesOnly = true
        slider.isContinuous = true
        return slider
    }
    private let curve = EQCurveView()
    private let masterLabel = NSTextField(labelWithString: "")
    private var pendingApply: Task<Void, Never>?
    private var previousIndices = Array(repeating: 10, count: EqualizerCurve.bandsHz.count)

    init(initial: EqualizerCurve?, onApply: @escaping (EqualizerCurve) -> Void) {
        self.onApply = onApply
        super.init(frame: .zero)
        for (index, slider) in sliders.enumerated() {
            slider.tag = index
            slider.target = self
            slider.action = #selector(sliderMoved(_:))
        }
        let bands = zip(sliders, EqualizerCurve.bandsHz).map { slider, hz in
            Self.column(slider: slider, label: hz >= 1000 ? "\(Int(hz / 1000))k" : "\(Int(hz))")
        }
        let bandRow = NSStackView(views: bands)
        bandRow.distribution = .fillEqually
        bandRow.spacing = 2

        let flat = NSButton(title: "Flat", target: self, action: #selector(flatPressed))
        let importButton = NSButton(title: "Import AutoEQ…", target: self, action: #selector(importPressed))
        masterLabel.font = .systemFont(ofSize: 10)
        masterLabel.textColor = .secondaryLabelColor
        let buttons = NSStackView(views: [flat, importButton, masterLabel])
        buttons.spacing = 8

        let column = NSStackView(views: [curve, bandRow, buttons])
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
            curve.widthAnchor.constraint(equalTo: column.widthAnchor),
            bandRow.widthAnchor.constraint(equalTo: column.widthAnchor),
            bandRow.heightAnchor.constraint(equalToConstant: 120),
        ])
        setGains(initial?.gainsDb ?? Array(repeating: 0, count: EqualizerCurve.bandsHz.count))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func apply(state: EarbudState, lastCurve: EqualizerCurve?) {
        masterLabel.stringValue = lastCurve.map { "Master \(Int($0.masterGainDb)) dB" } ?? "Equalizer is not read back"
    }

    private static func column(slider: NSSlider, label: String) -> NSView {
        let caption = NSTextField(labelWithString: label)
        caption.font = .systemFont(ofSize: 9)
        caption.alignment = .center
        let stack = NSStackView(views: [slider, caption])
        stack.orientation = .vertical
        stack.spacing = 2
        slider.setAccessibilityLabel("\(label) Hz gain")
        return stack
    }

    private func setGains(_ gains: [Double]) {
        for (slider, gain) in zip(sliders, gains) {
            slider.doubleValue = Double(EqualizerCurve.gainPositionsDb.firstIndex(of: gain) ?? 10)
        }
        previousIndices = sliders.map { Int($0.doubleValue.rounded()) }
        refreshCurve()
    }

    private func currentGains() -> [Double] {
        sliders.map { EqualizerCurve.gainPositionsDb[Int($0.doubleValue.rounded())] }
    }

    private func refreshCurve() {
        curve.gainsDb = currentGains()
    }

    /// A trackpad detent when a band settles on 0 dB, the position that means "no change".
    @objc private func sliderMoved(_ sender: NSSlider) {
        let index = Int(sender.doubleValue.rounded())
        if index == 10, previousIndices[sender.tag] != 10 {
            Motion.detent()
        }
        previousIndices[sender.tag] = index
        refreshCurve()
        scheduleApply()
    }

    private func scheduleApply() {
        pendingApply?.cancel()
        pendingApply = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled, let self else { return }
            guard let curve = try? EqualizerCurve.snapped(self.currentGains()) else { return }
            self.onApply(curve)
        }
    }

    @objc private func flatPressed() {
        setGains(Array(repeating: 0, count: sliders.count))
        scheduleApply()
    }

    @objc private func importPressed() {
        let panel = NSOpenPanel()
        panel.message = "Choose an AutoEQ or EqualizerAPO profile (.txt or .json)."
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importCurve(from: url)
    }

    private func importCurve(from url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let profile = url.pathExtension.lowercased() == "json"
                ? try PEQParser.parse(json: data)
                : try PEQParser.parse(text: String(decoding: data, as: UTF8.self))
            let fitted = try AutoEQSolver.curve(for: profile)
            setGains(fitted.gainsDb)
            onApply(fitted)
        } catch {
            let alert = NSAlert()
            alert.messageText = "This file is not a usable EQ profile."
            alert.informativeText = "\(error)"
            alert.runModal()
        }
    }
}
