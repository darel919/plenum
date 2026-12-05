// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import PlenumCore

/// How the HUD is shown. The menu bar popover is a quick menu with a button that opens the full window.
enum HUDStyle {
    case popover(openWindow: () -> Void)
    case window
}

/// The content of the popover and the main window: a device switcher over the available devices, then the
/// sections of the selected device. Each device brings its own surface, so this class owns only the switcher,
/// the layout rules, and the footer for its style.
@MainActor
final class HUDViewController: NSViewController {
    static let popoverWidth: CGFloat = 320
    /// The sections the popover shows. The window shows every section a device declares.
    private static let popoverSections: Set<HUDSection> = [.battery, .noise, .speakerVolume]
    private static let preferredDevicePreference = "PlenumPreferredDeviceID"

    var onLayoutChange: (() -> Void)?

    private let surfaces: [any DevicePopoverSurface]
    private let style: HUDStyle
    private let deviceSwitch = NSSegmentedControl(labels: [], trackingMode: .selectOne, target: nil, action: nil)
    private let openWindowButton = NSButton(title: "Open Plenum", target: nil, action: nil)
    private var preferredDeviceID: String?
    private var choseDeviceInThisPresentation = false
    private var laidOutSections: Set<HUDSection> = []

    init(surfaces: [any DevicePopoverSurface], style: HUDStyle) {
        self.surfaces = surfaces
        self.style = style
        preferredDeviceID = UserDefaults.standard.string(forKey: Self.preferredDevicePreference)
        super.init(nibName: nil, bundle: nil)
        for surface in surfaces {
            surface.bind(
                onChange: { [weak self] in self?.refresh() },
                onLayoutChange: { [weak self] in self?.onLayoutChange?() }
            )
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func loadView() {
        deviceSwitch.target = self
        deviceSwitch.action = #selector(deviceSwitched)
        openWindowButton.target = self
        openWindowButton.action = #selector(openWindowPressed)

        let stack = NSStackView(views: stackedViews)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = isPopover ? 14 : 20
        let inset: CGFloat = isPopover ? 16 : 24
        stack.edgeInsets = NSEdgeInsets(top: inset, left: inset, bottom: inset, right: inset)
        stack.translatesAutoresizingMaskIntoConstraints = false
        for surface in surfaces {
            for entry in surface.sections {
                entry.view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -2 * inset).isActive = true
            }
        }

        if isPopover {
            let glass = NSGlassEffectView()
            glass.cornerRadius = 16
            let content = NSView()
            content.addSubview(stack)
            NSLayoutConstraint.activate([
                content.widthAnchor.constraint(equalToConstant: Self.popoverWidth),
                stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
                stack.topAnchor.constraint(equalTo: content.topAnchor),
                stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            ])
            glass.contentView = content
            view = glass
        } else {
            let background = HUDWindowBackground()
            background.material = .windowBackground
            background.blendingMode = .behindWindow
            background.state = .followsWindowActiveState
            background.addSubview(stack)
            NSLayoutConstraint.activate([
                stack.leadingAnchor.constraint(equalTo: background.leadingAnchor),
                stack.trailingAnchor.constraint(equalTo: background.trailingAnchor),
                stack.topAnchor.constraint(equalTo: background.topAnchor),
                stack.bottomAnchor.constraint(equalTo: background.bottomAnchor),
            ])
            view = background
        }
        refresh()
    }

    /// Removes the device callbacks, so a closed popover or window holds no references to its devices.
    func unbind() {
        for surface in surfaces {
            surface.unbind()
        }
    }

    /// Renders every surface and applies the layout for the selected device.
    func refresh() {
        guard isViewLoaded else { return }
        for surface in surfaces {
            surface.refresh()
        }
        applyLayout()
    }

    /// The switcher, then each surface's footer and sections. The window puts a footer first, so the connect
    /// button and the earbud chooser are at the top, not below the controls. The popover ends with its open-window button.
    private var stackedViews: [NSView] {
        var views: [NSView] = [deviceSwitch]
        for surface in surfaces {
            if !isPopover {
                views += surface.selectedOnlyViews
            }
            views += surface.sections.map { $0.view }
        }
        if isPopover {
            views.append(openWindowButton)
        }
        return views
    }

    /// Shows the selected device's sections that this style allows, and its footer in the window. The switcher
    /// lists the devices available now. The popover resizes when the visible sections change.
    private func applyLayout() {
        let available = availableSurfaces
        let activeOutput = available.first { $0.isCurrentAudioOutput }
        let activeSession = available.first { $0.hasActiveSession }
        let activeDevice =
            choseDeviceInThisPresentation
            ? nil
            : (activeOutput ?? activeSession)?.device.manifest.identity.deviceID
        let selectedID = DeviceChoice.resolve(
            preferred: preferredDeviceID,
            active: activeDevice,
            available: available.map { $0.device.manifest.identity.deviceID }
        )
        showDeviceSwitch(available, selectedID: selectedID)

        let selected = available.first { $0.device.manifest.identity.deviceID == selectedID }
        let declared = selected.map { HUDLayout.sections(for: $0.device.manifest) } ?? []
        let visible = declared.intersection(allowedSections).filter { selected?.isSectionAvailable($0) == true }
        for surface in surfaces {
            for entry in surface.sections {
                entry.view.isHidden = !visible.contains(entry.section)
            }
            for view in surface.selectedOnlyViews {
                view.isHidden = surface !== selected
            }
        }

        if laidOutSections != visible {
            laidOutSections = visible
            onLayoutChange?()
        }
    }

    private var isPopover: Bool {
        if case .popover = style { return true }
        return false
    }

    private var allowedSections: Set<HUDSection> {
        isPopover ? Self.popoverSections : Set(HUDSection.allCases)
    }

    private var availableSurfaces: [any DevicePopoverSurface] {
        surfaces.filter { $0.device.isAvailable }
    }

    private func showDeviceSwitch(_ available: [any DevicePopoverSurface], selectedID: String?) {
        deviceSwitch.isHidden = available.count < 2
        deviceSwitch.segmentCount = available.count
        for (index, surface) in available.enumerated() {
            deviceSwitch.setLabel(surface.device.switchLabel, forSegment: index)
        }
        deviceSwitch.selectedSegment = available.firstIndex { $0.device.manifest.identity.deviceID == selectedID } ?? -1
    }

    @objc private func deviceSwitched() {
        let available = availableSurfaces
        guard available.indices.contains(deviceSwitch.selectedSegment) else { return }
        preferredDeviceID = available[deviceSwitch.selectedSegment].device.manifest.identity.deviceID
        choseDeviceInThisPresentation = true
        UserDefaults.standard.set(preferredDeviceID, forKey: Self.preferredDevicePreference)
        refresh()
    }

    @objc private func openWindowPressed() {
        if case .popover(let openWindow) = style { openWindow() }
    }
}

private final class HUDWindowBackground: NSVisualEffectView {
    override var isFlipped: Bool { true }
}
