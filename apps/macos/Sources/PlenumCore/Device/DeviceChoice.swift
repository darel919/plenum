// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Resolves the device to show, favoring an active device over the last user choice.
public enum DeviceChoice {
    public static func resolve(preferred: String?, active: String?, available: [String]) -> String? {
        if let active, available.contains(active) { return active }
        return resolve(preferred: preferred, available: available)
    }

    public static func resolve(preferred: String?, available: [String]) -> String? {
        if let preferred, available.contains(preferred) { return preferred }
        return available.first
    }
}
