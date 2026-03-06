// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "ScreenSweep",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "ScreenSweep",
            path: "Sources/ScreenSweep"
        )
    ]
)
