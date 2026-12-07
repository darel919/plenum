// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import CoreAudio

/// A CoreAudio property listener that calls `handler` on the main actor. It is removed when released, so an owner
/// can drop a listener by dropping its reference.
public final class AudioPropertyListener {
    private let object: AudioObjectID
    private var address: AudioObjectPropertyAddress
    private let block: AudioObjectPropertyListenerBlock

    public init?(
        object: AudioObjectID, selector: AudioObjectPropertySelector,
        handler: @escaping @MainActor @Sendable () -> Void
    ) {
        self.object = object
        address = AudioDevices.address(selector)
        block = { _, _ in
            Task { @MainActor in handler() }
        }
        guard AudioObjectAddPropertyListenerBlock(object, &address, DispatchQueue.main, block) == noErr else {
            return nil
        }
    }

    deinit {
        AudioObjectRemovePropertyListenerBlock(object, &address, DispatchQueue.main, block)
    }
}
