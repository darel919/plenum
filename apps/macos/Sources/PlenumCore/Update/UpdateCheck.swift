// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import Foundation

public enum UpdateOutcome: Equatable, Sendable {
    case upToDate
    case available(Release)
    /// The running build has no commit to compare, so it cannot tell whether an update exists.
    case notAReleaseBuild
}

public enum UpdateCheck {
    /// Builds are compared by commit. The version and date in the tag come from the same commit, so a matching
    /// commit means the same build.
    public static func decide(build: AppBuild?, latest: Release) -> UpdateOutcome {
        guard let build else { return .notAReleaseBuild }
        return build.tag.commit == latest.tag.commit ? .upToDate : .available(latest)
    }

    /// Throws unless an unpacked app is Plenum and is the exact release that was downloaded.
    public static func validatePackage(infoDictionary info: [String: Any], expected: Release) throws {
        guard info["CFBundleIdentifier"] as? String == AppBuild.bundleIdentifier else {
            throw UpdateError.wrongPackage
        }
        guard AppBuild(infoDictionary: info)?.tag == expected.tag else {
            throw UpdateError.wrongPackage
        }
    }
}
