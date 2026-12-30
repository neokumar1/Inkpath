// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Inkpath",
    platforms: [.macOS(.v26)],
    targets: [
        // What the pointer did, how far it went, and the file each day is kept in. No windows.
        .target(name: "InkpathCore"),
        // Turns a day into a print.
        .target(name: "InkpathPrint", dependencies: ["InkpathCore"]),
        .executableTarget(name: "Inkpath", dependencies: ["InkpathCore", "InkpathPrint"], swiftSettings: [.defaultIsolation(MainActor.self)]),
        // Developer tool: draws made-up days to images, so the look can be checked without waiting a day.
        .executableTarget(name: "InkpathRender", dependencies: ["InkpathCore", "InkpathPrint"]),
        .testTarget(name: "InkpathTests", dependencies: ["Inkpath"], swiftSettings: [.defaultIsolation(MainActor.self)]),
        .testTarget(name: "InkpathCoreTests", dependencies: ["InkpathCore"]),
        .testTarget(name: "InkpathPrintTests", dependencies: ["InkpathCore", "InkpathPrint"]),
    ]
)
