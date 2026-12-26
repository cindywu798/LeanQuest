// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LeanQuest",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "LeanQuestCore",
            targets: ["LeanQuestCore"]
        )
    ],
    targets: [
        .target(
            name: "LeanQuestCore",
            path: "LeanQuest",
            exclude: [
                "Assets.xcassets",
                "LeanQuest.entitlements",
                "PrivacyInfo.xcprivacy",
                "LeanQuestApp.swift",
                "ContentView.swift",
                "Engine/LeanSyntaxHighlighter.swift",
                "Views"
            ],
            sources: [
                "Models",
                "Engine/LeanExpressionParser.swift",
                "Engine/LeanProofEngine.swift",
                "Data",
                "ViewModels"
            ]
        ),
        .testTarget(
            name: "LeanQuestTests",
            dependencies: ["LeanQuestCore"],
            path: "Tests/LeanQuestTests"
        )
    ]
)
