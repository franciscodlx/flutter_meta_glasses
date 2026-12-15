// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "meta_glasses_ios",
    platforms: [
        // Meta Wearables DAT requires iOS 17.2.
        .iOS("17.2")
    ],
    products: [
        .library(name: "meta-glasses-ios", targets: ["meta_glasses_ios"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
        // Dynamic xcframeworks; as SwiftPM binary targets of the app, Xcode embeds them.
        .package(url: "https://github.com/meta/meta-wearables-dat-ios.git", exact: "1.1.0"),
    ],
    targets: [
        .target(
            name: "meta_glasses_ios",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
                .product(name: "MWDATCore", package: "meta-wearables-dat-ios"),
                .product(name: "MWDATCamera", package: "meta-wearables-dat-ios"),
                .product(name: "MWDATMockDevice", package: "meta-wearables-dat-ios"),
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy"),
                // Sample photo of the simulated glasses (debug builds).
                .copy("Resources/mock-glasses.jpg"),
            ]
        )
    ]
)
