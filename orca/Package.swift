// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "ORCAAstroLabCore",
    platforms: [.macOS(.v13)],
    products: [.library(name: "ORCAAstroLabCore", targets: ["ORCAAstroLabCore"])],
    targets: [
        .target(name: "ORCAAstroLabCore", path: "ORCAAstroLab/Core"),
        .testTarget(name: "ORCAAstroLabCoreTests", dependencies: ["ORCAAstroLabCore"], path: "ORCAAstroLabTests")
    ]
)
