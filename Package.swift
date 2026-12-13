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
        .executable(name: "FuelRingsUninstall", targets: ["FuelRingsUninstall"]),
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
        .executableTarget(name: "FuelRingsUninstall"),
        .testTarget(
            name: "FuelRingsUninstallTests",
            dependencies: ["FuelRingsUninstall", "FuelRingsCore"]
        ),
        .testTarget(
            name: "FuelRingsCoreTests",
            dependencies: ["FuelRingsCore", "FuelRingsUI"],
            path: "Tests/FuelRingsCoreTests"
        )
    ]
)
