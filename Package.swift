// swift-tools-version:5.9
import PackageDescription

// The platform-independent core (rules, board geometry, commentary, saving). Builds and tests on macOS and Linux
// with `swift test`; the SwiftUI app in FlightRisk/ depends on it.
let package = Package(
    name: "FlightRiskCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "FlightRiskCore", targets: ["FlightRiskCore"])],
    targets: [
        .target(name: "FlightRiskCore"),
        .testTarget(name: "FlightRiskCoreTests", dependencies: ["FlightRiskCore"]),
    ]
)
