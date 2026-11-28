// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Argus",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "ArgusCore"),
        .executableTarget(name: "Argus", dependencies: ["ArgusCore"]),
        .testTarget(name: "ArgusCoreTests", dependencies: ["ArgusCore"])
    ]
)
