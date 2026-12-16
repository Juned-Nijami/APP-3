// swift-tools-version: 6.0
import PackageDescription

// Business logic for FitStart. Foundation only: no SwiftUI, SwiftData or other Apple UI frameworks,
// so the rules stay portable (Kotlin port) and the tests run anywhere Swift runs.
let package = Package(
    name: "FitStartCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "FitStartCore", targets: ["FitStartCore"])
    ],
    targets: [
        .target(name: "FitStartCore"),
        .testTarget(name: "FitStartCoreTests", dependencies: ["FitStartCore"])
    ]
)
