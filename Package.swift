// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ClipClean",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "ClipClean", targets: ["ClipClean"])
    ],
    targets: [
        .executableTarget(
            name: "ClipClean",
            path: "Sources"
        )
    ]
)
