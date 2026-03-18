// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "PrivateAnalytics",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        .library(name: "PrivateAnalytics", targets: ["PrivateAnalytics"]),
    ],
    targets: [
        .target(name: "PrivateAnalytics"),
        .testTarget(
            name: "PrivateAnalyticsTests",
            dependencies: ["PrivateAnalytics"]
        ),
    ]
)
