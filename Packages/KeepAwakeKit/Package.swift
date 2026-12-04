// swift-tools-version: 6.2

import PackageDescription

let strictSettings: [SwiftSetting] = [
    .unsafeFlags(["-warnings-as-errors"])
]

let package = Package(
    name: "KeepAwakeKit",
    defaultLocalization: "en",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "KeepAwakeCore", targets: ["KeepAwakeCore"]),
        .library(name: "KeepAwakeSystem", targets: ["KeepAwakeSystem"]),
        .library(name: "KeepAwakePresentation", targets: ["KeepAwakePresentation"]),
    ],
    targets: [
        // Cœur métier en Swift pur : ne dépend que de Foundation (vérifié en CI).
        .target(
            name: "KeepAwakeCore",
            swiftSettings: strictSettings
        ),
        // Adaptateurs macOS (IOKit, notifications…) qui implémentent les ports du cœur.
        .target(
            name: "KeepAwakeSystem",
            dependencies: ["KeepAwakeCore"],
            resources: [.process("Resources")],
            swiftSettings: strictSettings
        ),
        // Modèle de présentation de l'app (AppModel), testable sans SwiftUI : ne dépend que du cœur.
        .target(
            name: "KeepAwakePresentation",
            dependencies: ["KeepAwakeCore"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "KeepAwakePresentationTests",
            dependencies: ["KeepAwakePresentation", "KeepAwakeTestSupport"],
            swiftSettings: strictSettings
        ),
        // Horloge de test et fakes des ports, partagés par toutes les cibles de test.
        .target(
            name: "KeepAwakeTestSupport",
            dependencies: ["KeepAwakeCore"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "KeepAwakeTestSupportTests",
            dependencies: ["KeepAwakeTestSupport"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "KeepAwakeCoreTests",
            dependencies: ["KeepAwakeCore", "KeepAwakeTestSupport"],
            swiftSettings: strictSettings
        ),
        .testTarget(
            name: "KeepAwakeSystemTests",
            dependencies: ["KeepAwakeSystem"],
            swiftSettings: strictSettings
        ),
    ]
)
