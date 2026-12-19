// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Eokkae",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.11.0"),
    ],
    targets: [
        .target(name: "PostureCore"),
        .target(name: "EokkaeArt"),
        .executableTarget(
            name: "Eokkae",
            dependencies: ["PostureCore", "EokkaeArt", .product(name: "Sparkle", package: "Sparkle")]
        ),
        .executableTarget(name: "EokkaeIconTool", dependencies: ["EokkaeArt"]),
        .testTarget(name: "PostureCoreTests", dependencies: ["PostureCore"]),
        .testTarget(name: "EokkaeTests", dependencies: ["Eokkae", "PostureCore"]),
    ]
)
