// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SkrrtCore",
    platforms: [.macOS(.v13)],
    products: [.library(name: "SkrrtCore", targets: ["SkrrtCore"])],
    targets: [
        .target(name: "SkrrtCore"),
        .testTarget(name: "SkrrtCoreTests", dependencies: ["SkrrtCore"]),
    ]
)
