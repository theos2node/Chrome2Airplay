// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "Chrome2AirplayHost",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Chrome2AirplayHost", targets: ["Chrome2AirplayHost"])
    ],
    targets: [
        .executableTarget(name: "Chrome2AirplayHost")
    ]
)
