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
    dependencies: [
        .package(url: "https://github.com/nalexn/ViewInspector.git", from: "0.10.0"),
    ],
    targets: [
        .target(name: "CaravanEngine"),
        .testTarget(name: "CaravanEngineTests", dependencies: ["CaravanEngine", "ViewInspector"]),
    ]
)
