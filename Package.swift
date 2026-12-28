// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "GoViet",
    defaultLocalization: "vi",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "GoViet", targets: ["GoViet"])],
    targets: [
        .target(name: "VietCore"),
        .executableTarget(name: "GoViet", dependencies: ["VietCore"]),
        .testTarget(name: "VietCoreTests", dependencies: ["VietCore"]),
        .testTarget(name: "GoVietTests", dependencies: ["GoViet", "VietCore"])
    ]
)
