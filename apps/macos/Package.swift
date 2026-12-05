// swift-tools-version: 6.2
// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only
import PackageDescription

// Each device is one target named after its folder under DeviceProfiles/. Generic code lives in
// PlenumCore. The app shell lives in App/ and is the only executable.
let package = Package(
    name: "Plenum",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Plenum", targets: ["Plenum"])
    ],
    targets: [
        .target(name: "PlenumCore"),
        .target(name: "EarFunAirPro4i", dependencies: ["PlenumCore"], path: "DeviceProfiles/EarFunAirPro4i"),
        .target(name: "GoogleNestMini2", dependencies: ["PlenumCore"], path: "DeviceProfiles/GoogleNestMini2"),
        .target(name: "TestSupport", dependencies: ["PlenumCore"], path: "Tests/TestSupport"),
        .executableTarget(
            name: "Plenum",
            dependencies: ["PlenumCore", "EarFunAirPro4i", "GoogleNestMini2"],
            path: "App",
            linkerSettings: [
                .linkedFramework("IOBluetooth"), .linkedFramework("CoreAudio"), .linkedFramework("Carbon"),
            ]
        ),
        .testTarget(
            name: "PlenumCoreTests", dependencies: ["PlenumCore", "EarFunAirPro4i", "GoogleNestMini2", "TestSupport"]),
        .testTarget(name: "EarFunAirPro4iTests", dependencies: ["EarFunAirPro4i", "PlenumCore", "TestSupport"]),
        .testTarget(name: "GoogleNestMini2Tests", dependencies: ["GoogleNestMini2", "PlenumCore", "TestSupport"]),
    ]
)
