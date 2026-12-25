// swift-tools-version: 6.0
import PackageDescription
// Runs the app's own Gemma.swift on a Mac with real sound, because simulators and tests can't. See .github/workflows/mind.yml.
let package = Package(name: "hear", platforms: [.macOS(.v15)],
    dependencies: [.package(path: "../../Core"), .package(url: "https://github.com/google-ai-edge/LiteRT-LM.git", exact: "0.21.0")],
    targets: [.executableTarget(name: "hear", dependencies: [.product(name: "NepaliCore", package: "Core"), .product(name: "LiteRTLM", package: "LiteRT-LM")])])
