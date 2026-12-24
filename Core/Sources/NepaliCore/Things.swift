import Foundation

/// Something the camera can name. `sees` holds the labels Apple's image recognition uses for it.
public struct Sight: Codable, Hashable, Sendable, Identifiable {
    public var ne: String, ro: String, en: String, sees: [String]
    /// Its recording, in the learner's own voice.
    public var clip: String
    public var id: String { ne }
    public var sound: URL? { Bundle.module.url(forResource: clip, withExtension: "mp3", subdirectory: "things") }

    public static let all: [Sight] = {
        do { return try JSONDecoder().decode([Sight].self, from: Data(contentsOf: Bundle.module.url(forResource: "things", withExtension: "json")!)) }
        catch { fatalError("things.json can't be read: \(error)") }
    }()

    /// The fixed-list word for the surest label that has one. Unsure labels name nothing.
    public static func named(_ labels: [(id: String, confidence: Float)], in all: [Sight] = Sight.all) -> Sight? {
        labels.filter { $0.confidence > 0.3 }.sorted { $0.confidence > $1.confidence }.lazy
            .compactMap { l in all.first { $0.sees.contains(l.id.lowercased().replacingOccurrences(of: " ", with: "_")) } }.first
    }
}
