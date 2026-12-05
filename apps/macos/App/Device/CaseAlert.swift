// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import Darwin
import PlenumCore

@MainActor
final class CaseAlert: NSObject, NSWindowDelegate {
    private let window: NSPanel
    private let request: AgentRequest

    static func run() -> Never {
        let application = NSApplication.shared
        application.setActivationPolicy(.accessory)
        let alert = CaseAlert()
        alert.show()
        withExtendedLifetime(alert) { application.run() }
        exit(0)
    }

    override init() {
        let known = CommandLine.arguments.contains("known")
        let failed = CommandLine.arguments.contains("failure")
        let paired = CommandLine.arguments.contains("connect")
        request = paired ? .connectBluetooth : .setupBluetooth
        window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 140),
            styleMask: [.titled, .closable, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        window.title = "Plenum"
        window.level = .floating
        window.isReleasedWhenClosed = false
        window.delegate = self
        let titleText =
            failed
            ? "Could not connect the earbuds" : (known ? "EarFun Air Pro 4i nearby" : "Nearby earbuds may be yours")
        let title = NSTextField(labelWithString: titleText)
        title.font = .boldSystemFont(ofSize: 14)
        let message = NSTextField(
            wrappingLabelWithString: paired
                ? "A nearby case may have opened. Connect your selected earbuds?"
                : "Open Bluetooth Settings to pair your earbuds.")
        let button = NSButton(
            title: paired ? "Connect" : "Open Bluetooth Settings", target: self, action: #selector(accept))
        let stack = NSStackView(views: [title, message, button])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        stack.edgeInsets = NSEdgeInsets(top: 14, left: 16, bottom: 14, right: 16)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor),
        ])
        window.contentView = content
    }

    private func show() {
        if let screen = NSScreen.main {
            let frame = screen.visibleFrame
            window.setFrameTopLeftPoint(NSPoint(x: frame.maxX - window.frame.width - 16, y: frame.maxY - 16))
        }
        window.orderFrontRegardless()
    }

    @objc private func accept() {
        if let path = try? AgentEndpoint.socketPath(), let fd = try? AgentSocket.connect(to: path) {
            AgentSocket.ignoreBrokenPipe(fd)
            var timeout = timeval(tv_sec: 1, tv_usec: 0)
            setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size))
            var buffer = [UInt8](repeating: 0, count: 4096)
            _ = Darwin.read(fd, &buffer, buffer.count)
            if let data = try? JSONEncoder().encode(request) {
                let message = LineFramer.frame(data)
                _ = message.withUnsafeBytes { Darwin.write(fd, $0.baseAddress, $0.count) }
            }
            Darwin.shutdown(fd, SHUT_WR)
            _ = Darwin.read(fd, &buffer, buffer.count)
            Darwin.close(fd)
        }
        NSApp.terminate(nil)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.terminate(nil)
    }
}
