// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import PlenumCore

/// Runs update checks and the install. Nothing checks on a timer: a check runs once at launch when enabled, or when
/// the user chooses Check for Updates.
@MainActor
final class UpdateController {
    private static let launchCheckKey = "checkForUpdatesAtLaunch"
    private var isChecking = false

    var checksAtLaunch: Bool {
        get { UserDefaults.standard.object(forKey: Self.launchCheckKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: Self.launchCheckKey) }
    }

    /// Dev builds have no commit to compare, so they skip the launch check.
    func checkAtLaunch() {
        guard checksAtLaunch, AppBuild(infoDictionary: infoDictionary) != nil else { return }
        Task { await check(announceResult: false) }
    }

    func checkNow() {
        Task { await check(announceResult: true) }
    }

    private var infoDictionary: [String: Any] {
        Bundle.main.infoDictionary ?? [:]
    }

    private func check(announceResult: Bool) async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        let repository = infoDictionary["PlenumUpdateRepository"] as? String ?? ""
        do {
            let latest = try await UpdateChecker.latestRelease(repository: repository)
            let outcome = UpdateCheck.decide(build: AppBuild(infoDictionary: infoDictionary), latest: latest)
            handle(outcome, announceResult: announceResult)
        } catch {
            if announceResult { showError("Plenum could not check for updates.", error) }
        }
    }

    private func handle(_ outcome: UpdateOutcome, announceResult: Bool) {
        switch outcome {
        case .available(let release):
            offerInstall(release)
        case .upToDate where announceResult:
            showMessage("Plenum is up to date.", "You are running the latest release.")
        case .notAReleaseBuild where announceResult:
            showMessage(
                "This build cannot check for updates.",
                "Install a release build from GitHub to use update checks.")
        case .upToDate, .notAReleaseBuild:
            break
        }
    }

    private func offerInstall(_ release: Release) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = "Plenum \(release.tag) is available"
        alert.informativeText = "Plenum downloads the release, checks it, replaces this app, and reopens it."
        alert.addButton(withTitle: "Install and Relaunch")
        alert.addButton(withTitle: "Later")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        Task { await install(release) }
    }

    private func install(_ release: Release) async {
        do {
            let archive = try await UpdateDownloader.download(release)
            let staged = try await UpdateInstaller.stage(archive: archive, expected: release)
            try replaceAndRelaunch(with: staged)
        } catch {
            showError("Plenum could not install the update.", error)
        }
    }

    private func replaceAndRelaunch(with staged: URL) throws {
        let installed = Bundle.main.bundleURL
        let folder = installed.deletingLastPathComponent()
        guard FileManager.default.isWritableFile(atPath: folder.path) else {
            throw UpdateError.notWritable(folder.path)
        }
        try UpdateRelauncher.launchAfterQuit(replacing: installed, with: staged)
        NSApp.terminate(nil)
    }

    private func showError(_ title: String, _ error: Error) {
        showMessage(title, (error as? LocalizedError)?.errorDescription ?? "\(error)")
    }

    private func showMessage(_ title: String, _ detail: String) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
