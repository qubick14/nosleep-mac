// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NoSleep",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "NoSleep", targets: ["NoSleep"])
    ],
    targets: [
        .executableTarget(
            name: "NoSleep",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("IOKit"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
