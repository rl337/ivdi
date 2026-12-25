// swift-tools-version: 5.9
//
// The Swift package lives at the repository root so that SwiftPM can depend on it by URL:
//   .package(url: "https://github.com/rl337/ivdi.git", from: "0.1.0")
// The sources stay under swift/ beside the Go and Rust implementations.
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
        .library(name: "IVDI", targets: ["IVDI"]),
        .library(name: "IVDIStdlib", targets: ["IVDIStdlib"]),
    ],
    targets: [
        .target(name: "IVDI", path: "swift/Sources/IVDI"),
        .target(name: "IVDIStdlib", dependencies: ["IVDI"], path: "swift/Sources/IVDIStdlib"),
        .testTarget(name: "IVDITests", dependencies: ["IVDI"], path: "swift/Tests/IVDITests"),
        .testTarget(name: "IVDIStdlibTests", dependencies: ["IVDI", "IVDIStdlib"], path: "swift/Tests/IVDIStdlibTests"),
    ]
)
