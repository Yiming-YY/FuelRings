// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FuelRings",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "FuelRingsCore", targets: ["FuelRingsCore"]),
        .library(name: "FuelRingsUI", targets: ["FuelRingsUI"]),
        .executable(name: "FuelRingsSnapshotCLI", targets: ["FuelRingsSnapshotCLI"])
    ],
    targets: [
        .target(
            name: "FuelRingsCore",
            path: "Sources/FuelRingsCore"
        ),
        .target(
            name: "FuelRingsUI",
            dependencies: ["FuelRingsCore"],
            path: "Sources/FuelRingsUI"
        ),
        .executableTarget(
            name: "FuelRingsSnapshotCLI",
            dependencies: ["FuelRingsCore", "FuelRingsUI"],
            path: "Sources/FuelRingsSnapshotCLI"
        ),
        .testTarget(
            name: "FuelRingsCoreTests",
            dependencies: ["FuelRingsCore", "FuelRingsUI"],
            path: "Tests/FuelRingsCoreTests"
        )
    ]
)
