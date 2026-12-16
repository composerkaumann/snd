// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SndChecks",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "SndCore", path: "Snd", exclude: ["Picker.swift", "Resources", "Info.plist"]),
        .testTarget(name: "SndCoreTests", dependencies: ["SndCore"])
    ],
    swiftLanguageModes: [.v5]
)
