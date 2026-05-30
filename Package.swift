// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TUK",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "TUK",
            path: "Sources/TUK"
        )
    ]
)
