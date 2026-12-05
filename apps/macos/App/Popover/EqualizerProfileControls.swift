// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i
import PlenumCore

/// The preset and profile menu, and Save, Import and Export for the equalizer. A curve the user
/// picks or imports goes to `onChoose`, and the equalizer panel sends it to the earbuds.
@MainActor
final class EqualizerProfileControls: NSStackView {
    private let currentGains: () -> [Double]
    private let onChoose: ([Double]) -> Void
    private let store = NamedCurveStore(key: "equalizer-profiles.v1")
    private let picker = NSPopUpButton(frame: .zero, pullsDown: true)
    private var choices: [NamedBandCurve] = []

    init(currentGains: @escaping () -> [Double], onChoose: @escaping ([Double]) -> Void) {
        self.currentGains = currentGains
        self.onChoose = onChoose
        super.init(frame: .zero)

        picker.target = self
        picker.action = #selector(curvePicked)
        let save = NSButton(title: "Save…", target: self, action: #selector(savePressed))
        let importButton = NSButton(title: "Import…", target: self, action: #selector(importPressed))
        let export = NSButton(title: "Export…", target: self, action: #selector(exportPressed))
        let fromLink = NSButton(title: "Import from Link…", target: self, action: #selector(importLinkPressed))
        let buttons = NSStackView(views: [save, importButton, export])
        buttons.spacing = 6

        orientation = .vertical
        alignment = .leading
        spacing = 6
        for view in [picker, buttons, fromLink] as [NSView] {
            addArrangedSubview(view)
        }
        reloadChoices()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Presets first, then the user's saved profiles. The first menu item is the pull-down title.
    private func reloadChoices() {
        choices = EqualizerPresets.all + store.load()
        picker.removeAllItems()
        picker.addItem(withTitle: "Presets & Profiles")
        picker.addItems(withTitles: choices.map(\.name))
    }

    @objc private func curvePicked() {
        let index = picker.indexOfSelectedItem - 1
        guard choices.indices.contains(index) else { return }
        onChoose(choices[index].gainsDb)
    }

    @objc private func savePressed() {
        guard let name = promptForName(defaultName: "My EQ") else { return }
        store.save(NamedBandCurve(name: name, gainsDb: currentGains()))
        reloadChoices()
    }

    @objc private func importPressed() {
        let panel = NSOpenPanel()
        panel.message = "Choose an AutoEQ or EqualizerAPO profile (.txt or .json)."
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importCurve(from: url)
    }

    /// Fits the file to the ten bands, keeps it as a profile named after the file, and applies it.
    private func importCurve(from url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let isJSON = url.pathExtension.lowercased() == "json"
            try applyProfile(data, isJSON: isJSON, name: url.deletingPathExtension().lastPathComponent)
        } catch {
            showImportFailure(error)
        }
    }

    @objc private func importLinkPressed() {
        guard let text = promptForLink() else { return }
        Task { await importFromLink(text) }
    }

    /// Downloads a profile over https, then imports it the same way as a file.
    private func importFromLink(_ text: String) async {
        do {
            let url = try ProfileURL.secure(text)
            let data = try await ProfileDownloader.download(url)
            let name = url.deletingPathExtension().lastPathComponent
            let isJSON = url.pathExtension.lowercased() == "json"
            try applyProfile(data, isJSON: isJSON, name: name.isEmpty ? "Imported profile" : name)
        } catch {
            showImportFailure(error)
        }
    }

    /// Fits a profile to the ten bands, saves it under `name`, and applies it.
    private func applyProfile(_ data: Data, isJSON: Bool, name: String) throws {
        let profile =
            isJSON
            ? try PEQParser.parse(json: data)
            : try PEQParser.parse(text: String(decoding: data, as: UTF8.self))
        let gains = try AutoEQSolver.curve(for: profile).gainsDb
        store.save(NamedBandCurve(name: name, gainsDb: gains))
        reloadChoices()
        onChoose(gains)
    }

    private func promptForLink() -> String? {
        let field = NSTextField(string: "https://")
        field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
        let alert = NSAlert()
        alert.messageText = "Import an EQ profile from a link"
        alert.informativeText = "Only https:// links are accepted. A profile can be up to 1 MB."
        alert.accessoryView = field
        alert.addButton(withTitle: "Import")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        return field.stringValue
    }

    private func showImportFailure(_ error: Error) {
        let alert = NSAlert()
        alert.messageText = "This is not a usable EQ profile."
        alert.informativeText = (error as? LocalizedError)?.errorDescription ?? "\(error)"
        alert.runModal()
    }

    @objc private func exportPressed() {
        guard let curve = try? EqualizerCurve.snapped(currentGains()) else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "equalizer.txt"
        panel.message = "Saves the curve as EqualizerAPO text, which other EQ apps can read."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try PEQWriter.text(for: curve.peqProfile).write(to: url, atomically: true, encoding: .utf8)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    private func promptForName(defaultName: String) -> String? {
        let field = NSTextField(string: defaultName)
        field.frame = NSRect(x: 0, y: 0, width: 220, height: 24)
        let alert = NSAlert()
        alert.messageText = "Save this curve as a profile"
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let name = field.stringValue.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? nil : name
    }
}
