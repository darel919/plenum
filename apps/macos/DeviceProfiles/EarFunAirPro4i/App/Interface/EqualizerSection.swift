// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumCore
import SwiftUI

struct EqualizerSection: View {
    let model: EarbudModel
    @State private var library = EqualizerProfileLibrary()
    @State private var savingName: String?
    @State private var linkText: String?
    @State private var failure: String?

    private var equalizer: EqualizerModel { model.equalizer }

    var body: some View {
        Section {
            EqualizerCurveView(gainsDb: equalizer.gainsDb)
            EqualizerBandsView(model: equalizer)
            HStack {
                Menu("Presets") {
                    ForEach(library.choices, id: \.name) { curve in
                        Button(curve.name) { equalizer.choose(curve.gainsDb) }
                    }
                }
                .menuStyle(.button)
                Button("Flat") { equalizer.flatten() }
                Spacer()
                moreMenu
            }
            .buttonStyle(.bordered)
        } header: {
            Text("Equalizer")
        } footer: {
            Text(
                model.controller.lastEqualizer.map { "Master gain \(Int($0.masterGainDb)) dB" }
                    ?? "The earbuds do not report their EQ back.")
        }
        .alert("Save Profile", isPresented: isShown($savingName)) {
            TextField("Name", text: Binding(get: { savingName ?? "" }, set: { savingName = $0 }))
            Button("Save") { saveProfile() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Keep this curve as a named profile.")
        }
        .alert("Import from Link", isPresented: isShown($linkText)) {
            TextField("https://", text: Binding(get: { linkText ?? "" }, set: { linkText = $0 }))
            Button("Import") { importLink() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Only https:// links are accepted. A profile can be up to 1 MB.")
        }
        .alert("This is not a usable EQ profile.", isPresented: isShown($failure)) {
            Button("OK") {}
        } message: {
            Text(failure ?? "")
        }
    }

    private var moreMenu: some View {
        Menu("More", systemImage: "ellipsis.circle") {
            Button("Save as Profile…") { savingName = "My EQ" }
            Divider()
            Button("Import from File…") { importFile() }
            Button("Import from Link…") { linkText = "https://" }
            Button("Export…") { export() }
        }
        .menuStyle(.borderlessButton)
        .labelStyle(.iconOnly)
        .fixedSize()
    }

    private func isShown(_ value: Binding<String?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }

    private func saveProfile() {
        let name = (savingName ?? "").trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { library.save(name: name, gains: equalizer.gainsDb) }
    }

    private func importFile() {
        do {
            if let gains = try library.importFile() { equalizer.choose(gains) }
        } catch {
            failure = Self.message(for: error)
        }
    }

    private func importLink() {
        guard let text = linkText else { return }
        Task {
            do {
                equalizer.choose(try await library.importLink(text))
            } catch {
                failure = Self.message(for: error)
            }
        }
    }

    private func export() {
        do {
            try library.export(gains: equalizer.gainsDb)
        } catch {
            failure = Self.message(for: error)
        }
    }

    private static func message(for error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? "\(error)"
    }
}
