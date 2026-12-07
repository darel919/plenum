// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import EarFunAirPro4i
import Observation
import PlenumCore

/// Presets and the user's saved EQ profiles, plus import from a file or an https link and export as text.
/// Every import fits the profile to the ten bands, keeps it under a name, and hands the gains back to apply.
@MainActor
@Observable
final class EqualizerProfileLibrary {
    private(set) var choices: [NamedBandCurve] = []
    @ObservationIgnored private let store = NamedCurveStore(key: "equalizer-profiles.v1")

    init() {
        reload()
    }

    func reload() {
        choices = EqualizerPresets.all + store.load()
    }

    func save(name: String, gains: [Double]) {
        store.save(NamedBandCurve(name: name, gainsDb: gains))
        reload()
    }

    func importFile() throws -> [Double]? {
        let panel = NSOpenPanel()
        panel.message = "Choose an AutoEQ or EqualizerAPO profile (.txt or .json)."
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        let data = try Data(contentsOf: url)
        return try fit(
            data, isJSON: url.pathExtension.lowercased() == "json", name: url.deletingPathExtension().lastPathComponent)
    }

    func importLink(_ text: String) async throws -> [Double] {
        let url = try ProfileURL.secure(text)
        let data = try await ProfileDownloader.download(url)
        let name = url.deletingPathExtension().lastPathComponent
        return try fit(
            data, isJSON: url.pathExtension.lowercased() == "json", name: name.isEmpty ? "Imported profile" : name)
    }

    func export(gains: [Double]) throws {
        let curve = try EqualizerCurve.snapped(gains)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "equalizer.txt"
        panel.message = "Saves the curve as EqualizerAPO text, which other EQ apps can read."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try PEQWriter.text(for: curve.peqProfile).write(to: url, atomically: true, encoding: .utf8)
    }

    private func fit(_ data: Data, isJSON: Bool, name: String) throws -> [Double] {
        let profile =
            isJSON
            ? try PEQParser.parse(json: data)
            : try PEQParser.parse(text: String(decoding: data, as: UTF8.self))
        let gains = try AutoEQSolver.curve(for: profile).gainsDb
        save(name: name, gains: gains)
        return gains
    }
}
