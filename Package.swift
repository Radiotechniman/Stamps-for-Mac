// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "FotoStempel",
    defaultLocalization: "nl",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "FotoStempelCore", targets: ["FotoStempelCore"]),
        .executable(name: "Stamps", targets: ["Stamps"])
    ],
    targets: [
        .target(
            name: "FotoStempelCore",
            path: "Sources/FotoStempelCore"
        ),
        .executableTarget(
            name: "Stamps",
            dependencies: ["FotoStempelCore"],
            path: "Sources/FotoStempel"
        ),
        .testTarget(
            name: "FotoStempelTests",
            dependencies: ["FotoStempelCore"],
            path: "Tests/FotoStempelTests"
        )
    ]
)
