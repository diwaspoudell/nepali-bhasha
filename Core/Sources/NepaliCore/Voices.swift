import Foundation

/// The computer-made voices that come with the app, and the shapes that speech is compared with.
public struct Voices: Sendable {
    public enum Role: String, Codable, Sendable, CaseIterable { case you, driver, mother, passenger, father, child, shop }
    let clips: [String: [String: String]]
    public let shapes: [String: [Ear.Shape]]

    public static let shared = Voices()

    init() {
        struct File: Decodable {
            struct Shape: Decodable { let data: Data; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); _ = try c.decode(Int.self); data = try c.decode(Data.self) } }
            let clips: [String: [String: String]], shapes: [String: [Shape]]
        }
        do {
            let f = try JSONDecoder().decode(File.self, from: Data(contentsOf: Bundle.module.url(forResource: "voices", withExtension: "json")!))
            clips = f.clips; shapes = f.shapes.mapValues { $0.map { Ear.open($0.data) } }
        } catch { fatalError("voices.json can't be read: \(error)") }
    }

    /// A recorded line in any of the voices.
    public func has(_ line: String) -> Bool { clips.values.contains { $0[line] != nil } }

    /// The recording of a line in this voice and no other.
    public func clip(_ line: String, only role: Role) -> URL? { clips[role.rawValue]?[line].flatMap { Bundle.module.url(forResource: $0, withExtension: nil, subdirectory: "voices") } }
    /// The recording of a line in someone's voice, or in any voice that has it.
    public func clip(_ line: String, _ role: Role = .you) -> URL? {
        let name = clips[role.rawValue]?[line] ?? Role.allCases.lazy.compactMap { clips[$0.rawValue]?[line] }.first
        return name.flatMap { Bundle.module.url(forResource: $0, withExtension: nil, subdirectory: "voices") } ?? Sight.all.first { $0.ne == line }?.sound
    }
}
