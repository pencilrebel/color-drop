// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ColorDrop",
    platforms: [.macOS(.v14)],
    targets: [
        // Pure color logic — no AppKit, so it can run anywhere (incl. tests).
        .target(
            name: "ColorDropCore",
            path: "Sources/ColorDropCore"
        ),
        // The menu bar app.
        .executableTarget(
            name: "ColorDrop",
            dependencies: ["ColorDropCore"],
            path: "Sources/ColorDrop"
        ),
        // Standalone test runner (no XCTest, so it works with Command Line Tools).
        // Run with: swift run ColorDropTests
        .executableTarget(
            name: "ColorDropTests",
            dependencies: ["ColorDropCore"],
            path: "Sources/ColorDropTests"
        )
    ]
)
