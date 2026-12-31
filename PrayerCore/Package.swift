// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PrayerCore",
    platforms: [.macOS(.v14)],
    products: [.library(name: "PrayerCore", targets: ["PrayerCore"])],
    dependencies: [
        .package(url: "https://github.com/batoulapps/adhan-swift", exact: "1.5.0"),
    ],
    targets: [
        .target(name: "PrayerCore", dependencies: [.product(name: "Adhan", package: "adhan-swift")]),
        .testTarget(name: "PrayerCoreTests", dependencies: ["PrayerCore"], resources: [.copy("official-times.json")]),
    ]
)
