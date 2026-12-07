// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import EarFunAirPro4i
import PlenumPlatform
import SwiftUI

/// What Plenum does on the Mac for the earbuds: microphone routing, spatial audio and app-aware settings.
struct MacSection: View {
    let model: EarbudModel

    private var features: MacFeaturesModel { model.macFeatures }

    private var alertShown: Binding<Bool> {
        Binding(get: { features.alertMessage != nil }, set: { _ in features.alertMessage = nil })
    }

    var body: some View {
        Section {
            Toggle(isOn: Binding(get: { model.hybridDeskMic }, set: { model.controller.setHybridDeskMic($0) })) {
                SettingLabel(
                    title: "Hybrid Desk Mic", detail: "Use the Mac’s mic and keep stereo playback",
                    symbol: "mic.fill", color: .red)
            }
            Toggle(isOn: Binding(get: { model.smartMicEnabled }, set: { model.controller.setSmartMic($0) })) {
                SettingLabel(
                    title: "Earbud Mic for Calls", detail: "Switch the input when a call starts",
                    symbol: "phone.fill", color: .green)
            }
            Toggle(isOn: Binding(get: { model.ldacAutoEnabled }, set: { model.controller.setLDACAuto($0) })) {
                SettingLabel(
                    title: "LDAC for USB-C Dongles", detail: "Turn LDAC on when a dongle is plugged in",
                    symbol: "cable.connector", color: .gray)
            }
            Toggle(isOn: Binding(get: { features.spatialActive }, set: { features.setSpatial($0) })) {
                SettingLabel(
                    title: "5.1 Spatial Aggregate Device", detail: "Adds a surround output to the Mac",
                    symbol: "cube.transparent.fill", color: .purple)
            }
            Toggle(isOn: Binding(get: { features.automationEnabled }, set: { features.setAutomation($0) })) {
                SettingLabel(
                    title: "Switch Settings by App", detail: "Apply a profile for the frontmost app",
                    symbol: "app.badge.fill", color: .teal)
            }
            if features.automationEnabled {
                AppProfilesEditor(features: features)
            }
            MicCheckRow(features: features)
        } header: {
            Text("On This Mac")
        } footer: {
            if let status = model.micNotice ?? features.earbudsInputStatus {
                Text(status)
            }
        }
        .alert("Plenum", isPresented: alertShown) {
            Button("OK") {}
        } message: {
            Text(features.alertMessage ?? "")
        }
    }
}

private struct MicCheckRow: View {
    let features: MacFeaturesModel

    var body: some View {
        LabeledContent("Mic Check") {
            HStack {
                if features.isMicChecking {
                    Text(features.micLevelText).monospacedDigit().foregroundStyle(.secondary)
                }
                Button(features.isMicChecking ? "Stop" : "Start") { features.toggleMicCheck() }
            }
        }
    }
}

private struct AppProfilesEditor: View {
    let features: MacFeaturesModel

    var body: some View {
        DisclosureGroup("App Profiles") {
            ForEach(features.profiles) { profile in
                AppProfileField(profile: profile, features: features)
            }
        }
    }
}

private struct AppProfileField: View {
    let profile: AutomationProfile
    let features: MacFeaturesModel
    @State private var text: String

    init(profile: AutomationProfile, features: MacFeaturesModel) {
        self.profile = profile
        self.features = features
        _text = State(initialValue: profile.bundleIdentifiers.joined(separator: ", "))
    }

    var body: some View {
        LabeledContent(profile.name) {
            TextField("com.example.app", text: $text)
                .textFieldStyle(.roundedBorder)
                .font(.system(.caption, design: .monospaced))
                .frame(width: 260)
                .onSubmit { features.setBundleIdentifiers(text, for: profile) }
        }
    }
}
