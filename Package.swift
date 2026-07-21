// swift-tools-version: 6.0
// Package.swift — SwiftMuse
//
// Declares the SwiftMuse library target and its test target.
// No external dependencies: only Apple's built-in frameworks are used.

import PackageDescription

let package = Package(
    name: "SwiftMuse",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1),
    ],
    products: [
        /// The SwiftMuse library. Add this product to your package dependencies.
        .library(name: "SwiftMuse", targets: ["SwiftMuse"]),
    ],
    targets: [
        .target(
            name: "SwiftMuse",
            path: "Sources/SwiftMuse",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
            ]
        ),
        .testTarget(
            name: "SwiftMuseTests",
            dependencies: ["SwiftMuse"],
            path: "Tests/SwiftMuseTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)
