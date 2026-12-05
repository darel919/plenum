// swift-tools-version: 6.2
// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import PackageDescription

let package = Package(
    name: "EarFunStudioControl",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "EarFunStudioControl", targets: ["EarFunStudioControl"]),
    ],
    targets: [
        .target(name: "EarFunCore"),
        .executableTarget(
            name: "EarFunStudioControl",
            dependencies: ["EarFunCore"],
            linkerSettings: [.linkedFramework("IOBluetooth"), .linkedFramework("CoreAudio"), .linkedFramework("Carbon")]
        ),
        .testTarget(name: "EarFunCoreTests", dependencies: ["EarFunCore"]),
    ]
)
