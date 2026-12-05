// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

/// Lists the paired Bluetooth devices so the user can pick the earbuds. Names are shown only to help the
/// user choose; the choice is stored by address.
@MainActor
final class EarbudChooserView: NSStackView {
    var onChoose: (() -> Void)?

    init() {
        super.init(frame: .zero)
        orientation = .vertical
        alignment = .leading
        spacing = 6
        // Starts hidden so the first time it is shown, the owner calls reload() to list the paired devices.
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// Rebuilds the list from the paired devices, so a device paired since the last view appears.
    func reload() {
        for view in arrangedSubviews {
            removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        addArrangedSubview(NSTextField(labelWithString: "Choose your earbuds"))
        for device in PairedEarbudFinder.pairedDevices() {
            guard let address = device.addressString, let name = device.name else { continue }
            let button = NSButton(title: name, target: self, action: #selector(chosen(_:)))
            button.identifier = NSUserInterfaceItemIdentifier(address)
            addArrangedSubview(button)
        }
    }

    @objc private func chosen(_ sender: NSButton) {
        guard let address = sender.identifier?.rawValue else { return }
        EarbudChoice.choose(address: address)
        onChoose?()
    }
}
