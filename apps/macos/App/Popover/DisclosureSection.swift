// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit

/// A titled row that expands downward to show a panel, animating its height like a
/// Control Center module. `onLayoutChange` lets the popover resize once the animation ends.
@MainActor
final class DisclosureSection: NSView {
    var onLayoutChange: (() -> Void)?
    private(set) var isExpanded = false

    private let header = NSButton(title: "", target: nil, action: nil)
    private let body: NSView
    private let container = NSView()
    private var heightConstraint: NSLayoutConstraint?

    init(title: String, body: NSView) {
        self.body = body
        super.init(frame: .zero)
        header.title = title
        header.setButtonType(.momentaryPushIn)
        header.bezelStyle = .inline
        header.alignment = .left
        header.font = .systemFont(ofSize: 13, weight: .medium)
        header.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil)
        header.imagePosition = .imageTrailing
        header.target = self
        header.action = #selector(headerPressed)

        container.wantsLayer = true
        container.layer?.masksToBounds = true
        body.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(body)
        NSLayoutConstraint.activate([
            body.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            body.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            body.topAnchor.constraint(equalTo: container.topAnchor),
        ])
        let height = container.heightAnchor.constraint(equalToConstant: 0)
        height.isActive = true
        heightConstraint = height

        let column = NSStackView(views: [header, container])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = 4
        column.translatesAutoresizingMaskIntoConstraints = false
        addSubview(column)
        NSLayoutConstraint.activate([
            column.leadingAnchor.constraint(equalTo: leadingAnchor),
            column.trailingAnchor.constraint(equalTo: trailingAnchor),
            column.topAnchor.constraint(equalTo: topAnchor),
            column.bottomAnchor.constraint(equalTo: bottomAnchor),
            container.widthAnchor.constraint(equalTo: column.widthAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    @objc private func headerPressed() {
        setExpanded(!isExpanded, animated: true)
    }

    func setExpanded(_ expanded: Bool, animated: Bool) {
        isExpanded = expanded
        header.image = NSImage(
            systemSymbolName: expanded ? "chevron.down" : "chevron.right", accessibilityDescription: nil)
        let target = expanded ? body.fittingSize.height : 0
        guard animated else {
            heightConstraint?.constant = target
            onLayoutChange?()
            return
        }
        NSAnimationContext.runAnimationGroup(
            { context in
                context.duration = 0.25
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
                heightConstraint?.animator().constant = target
            },
            completionHandler: { [weak self] in
                // AppKit calls the completion handler on the main thread.
                MainActor.assumeIsolated { self?.onLayoutChange?() }
            })
    }
}
