// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "QuotaRex",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .executable(name: "QuotaRex", targets: ["QuotaRex"]),
    ],
    targets: [
        .executableTarget(
            name: "QuotaRex",
            path: "Sources/QuotaRex",
            swiftSettings: [
                .swiftLanguageMode(.v6),
            ]
        ),
    ]
)
