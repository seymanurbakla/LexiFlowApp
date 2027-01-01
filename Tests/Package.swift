// swift-tools-version: 6.0

// Test-only package. App Playground packages (.swiftpm) cannot bundle their
// resources into a test target, so this package compiles the same source files
// (Sources/AppModule is a symlink to LexiFlowApp.swiftpm/App) as a library.

import PackageDescription

let package = Package(
    name: "LexiFlowTests",
    defaultLocalization: "tr",
    platforms: [.iOS("16.0")],
    products: [
        .library(name: "AppModule", targets: ["AppModule"])
    ],
    targets: [
        .target(
            name: "AppModule",
            path: "Sources/AppModule",
            exclude: ["LexiFlowApp.swift", "Assets.xcassets", "Resources"],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "AppModuleTests",
            dependencies: ["AppModule"],
            path: "AppModuleTests",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
