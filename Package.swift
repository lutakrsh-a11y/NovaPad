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
            path: "Sources/CMultitouchBridge",
            publicHeadersPath: "include"
        ),
        .target(
            name: "NovaPadCore",
            dependencies: ["CMultitouchBridge"],
            path: "Sources/NovaPadCore",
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
            path: "Sources/NovaPadApp",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("ServiceManagement")
            ]
        ),
        .testTarget(
            name: "NovaPadCoreTests",
            dependencies: ["NovaPadCore"],
            path: "Tests/NovaPadCoreTests"
        )
    ]
)
