// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/// Whether the agent holds an open link to the earbuds. The agent sends it to each window, so it is Codable.
public enum ConnectionState: Equatable, Codable {
    case disconnected
    case connecting
    case connected(name: String)
    case failed(String)
}
