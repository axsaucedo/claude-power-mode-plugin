// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PowerMode",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "PowerMode",
            path: "Sources",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("QuartzCore"),
            ]
        ),
        .testTarget(
            name: "PowerModeTests",
            dependencies: ["PowerMode"],
            path: "Tests"
        ),
    ]
)
