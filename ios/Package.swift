// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Caravan",
    platforms: [
        .iOS(.v16),
        .macOS(.v13),
    ],
    products: [
        .library(name: "CaravanEngine", targets: ["CaravanEngine"]),
    ],
    targets: [
        .target(name: "CaravanEngine"),
        .testTarget(name: "CaravanEngineTests", dependencies: ["CaravanEngine"]),
    ]
)
