// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Chooses the microphone the Mac should use. A call uses the earbuds' microphone. Otherwise the built-in
/// microphone is used, because the earbuds drop from stereo playback to the headset profile while they are
/// the input.
public enum MicRoutePlan {
    /// The device UID to make the default input, or nil when the input should stay as it is.
    public static func target(current: String?, builtIn: String?, earbuds: String?, callActive: Bool) -> String? {
        let wanted = callActive ? earbuds : builtIn
        guard let wanted, wanted != current else { return nil }
        return wanted
    }
}
