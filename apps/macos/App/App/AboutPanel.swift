// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import AppKit
import PlenumCore

/// The standard About panel, with the license line and a source link (AGPL-3.0 section 13).
/// The link comes from the EFSourceURL key in Info.plist.
@MainActor
enum AboutPanel {
    static func show() {
        let build = AppBuild(infoDictionary: Bundle.main.infoDictionary ?? [:])
        let buildLine = build.map { "Build \($0.tag)\n" } ?? ""
        let credits = NSMutableAttributedString(
            string: buildLine + "Licensed under AGPL-3.0-only.\nCopyright (C) 2026 darel919. All rights reserved.\n",
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor]
        )
        if let source = Bundle.main.object(forInfoDictionaryKey: "EFSourceURL") as? String,
            let url = URL(string: source)
        {
            credits.append(
                NSAttributedString(
                    string: "Source code",
                    attributes: [.font: NSFont.systemFont(ofSize: 11), .link: url]
                ))
        }
        NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
        NSApp.activate()
    }
}
