// swift-tools-version: 6.0
import PackageDescription

// Everything the app knows and decides, with no screens in it, so it can be tested in seconds.
let package = Package(
    name: "NepaliCore",
    platforms: [.iOS(.v18), .macOS(.v14), .watchOS(.v11)],
    products: [.library(name: "NepaliCore", targets: ["NepaliCore"])],
    targets: [
        .target(name: "NepaliCore", resources: [.process("Resources/content.json"), .process("Resources/voices.json"), .process("Resources/course.json"), .process("Resources/scenes.json"), .process("Resources/meaning.json"), .process("Resources/ways.json"), .process("Resources/answers.json"), .process("Resources/things.json"), .process("Resources/pieces.txt"), .process("Resources/talk.json"), .process("Resources/recall.json"), .process("Resources/abilities.json"), .process("Resources/firsts.json"), .process("Resources/checked.json"), .process("Resources/saying.json"), .process("Resources/said.json"), .process("Resources/words.txt"), .process("Resources/english.txt"), .copy("Resources/voices"), .copy("Resources/things")]),
        .testTarget(name: "NepaliCoreTests", dependencies: ["NepaliCore"], resources: [.copy("Fixtures")]),
    ]
)
