// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TopNotchShuffle",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "TopNotchShuffle", targets: ["TopNotchShuffle"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "TopNotchShuffle",
            dependencies: [],
            path: "Sources/TopNotchShuffle"
        )
    ]
)
