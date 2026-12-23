// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "NovaPad",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "NovaPadCore", targets: ["NovaPadCore"]),
        .executable(name: "NovaPad", targets: ["NovaPadApp"])
    ],
    targets: [
        .target(
            name: "CMultitouchBridge",
            path: "platform/macos/CMultitouchBridge",
            publicHeadersPath: "include"
        ),
        .target(
            name: "NovaPadCore",
            dependencies: ["CMultitouchBridge"],
            path: "platform/macos/NovaPadCore",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("IOKit")
            ]
        ),
        .executableTarget(
            name: "NovaPadApp",
            dependencies: ["NovaPadCore"],
            path: "platform/macos/NovaPadApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "NovaPadCoreTests",
            dependencies: ["NovaPadCore"],
            path: "tests/NovaPadCoreTests"
        )
    ]
)
