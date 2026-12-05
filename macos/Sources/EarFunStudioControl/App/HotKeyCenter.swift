// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Carbon
import Foundation

/// Global Option-Shift-E. Carbon hot keys need no Accessibility or Input Monitoring permission.
@MainActor
final class HotKeyCenter {
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
    }

    @discardableResult
    func register() -> Bool {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let userData else { return OSStatus(eventNotHandledErr) }
            let center = Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
            MainActor.assumeIsolated { center.action() }
            return noErr
        }, 1, &eventType, context, &handler)
        guard installed == noErr else { return false }
        let identifier = EventHotKeyID(signature: Self.fourCharCode("EFSC"), id: 1)
        let registered = RegisterEventHotKey(
            UInt32(kVK_ANSI_E), UInt32(optionKey | shiftKey), identifier, GetApplicationEventTarget(), 0, &hotKey
        )
        return registered == noErr
    }

    private static func fourCharCode(_ text: String) -> OSType {
        text.utf8.reduce(0) { ($0 << 8) + OSType($1) }
    }
}
