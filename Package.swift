// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LearnRead",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "ReadingCore", targets: ["ReadingCore"]),
        .executable(name: "ReadingReport", targets: ["ReadingReport"])
    ],
    targets: [
        .target(name: "ReadingCore"),
        .executableTarget(name: "ReadingReport", dependencies: ["ReadingCore"]),
        .testTarget(name: "ReadingCoreTests", dependencies: ["ReadingCore"])
    ]
)
