// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Picks the device the popover shows. The user's last choice stays selected while that device is
/// available; otherwise the first available device is shown.
public enum DeviceChoice {
    public static func resolve(preferred: String?, available: [String]) -> String? {
        if let preferred, available.contains(preferred) { return preferred }
        return available.first
    }
}
