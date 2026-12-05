// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import GoogleNestMini2
import Network

/// Browses `_googlecast._tcp` on the local network and reports the receivers it can parse.
/// Needs NSLocalNetworkUsageDescription and NSBonjourServices in Info.plist, or macOS hides the results.
@MainActor
final class CastDiscovery {
    struct Receiver: Equatable {
        let identity: CastDeviceIdentity
        let endpoint: NWEndpoint
    }

    var onChange: (([Receiver]) -> Void)?
    private var browser: NWBrowser?

    func start() {
        guard browser == nil else { return }
        let browser = NWBrowser(for: .bonjourWithTXTRecord(type: "_googlecast._tcp", domain: nil), using: .tcp)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let receivers = results.compactMap(Self.receiver(from:))
            Task { @MainActor in self?.onChange?(receivers) }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    func stop() {
        browser?.cancel()
        browser = nil
    }

    nonisolated static func receiver(from result: NWBrowser.Result) -> Receiver? {
        guard case .bonjour(let txt) = result.metadata,
            let identity = CastDeviceIdentity.parse(txt: txt.dictionary)
        else { return nil }
        return Receiver(identity: identity, endpoint: result.endpoint)
    }
}
