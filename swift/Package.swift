// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "IVDI",
    platforms: [
        .macOS(.v13),
        .iOS(.v16),
        .tvOS(.v16),
        .watchOS(.v9),
        .visionOS(.v1),
    ],
    products: [
        .library(
            name: "IVDI",
            targets: ["IVDI"]
        ),
    ],
    targets: [
        .target(
            name: "IVDI"
        ),
        .testTarget(
            name: "IVDITests",
            dependencies: ["IVDI"]
        ),
    ]
)
