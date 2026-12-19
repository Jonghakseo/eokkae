// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Eokkae",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "PostureCore"),
        .target(name: "EokkaeArt"),
        .executableTarget(name: "Eokkae", dependencies: ["PostureCore", "EokkaeArt"]),
        .executableTarget(name: "EokkaeIconTool", dependencies: ["EokkaeArt"]),
        .testTarget(name: "PostureCoreTests", dependencies: ["PostureCore"]),
        .testTarget(name: "EokkaeTests", dependencies: ["Eokkae", "PostureCore"]),
    ]
)
