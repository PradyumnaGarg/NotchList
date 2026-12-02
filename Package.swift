// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "NotchList",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "NotchList", path: "Sources/NotchList"),
        .testTarget(name: "NotchListTests", dependencies: ["NotchList"], path: "Tests/NotchListTests"),
    ]
)
