// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ShelfieKit",
    platforms: [.iOS(.v18)],
    products: [
        .library(name: "ShelfieKit", targets: ["ShelfieKit"])
    ],
    targets: [
        .target(name: "ShelfieKit")
    ]
)
