import Foundation

/// The few lines the widget may ask for, handed over by the app.
struct Glance: Codable, Equatable {
    struct Ask: Codable, Equatable { var cue: String, ne: String, ro: String, due: Int }
    var asks: [Ask] = []

    static let group = "group.com.diwaspoudel.nepalibhasha"
    private static var file: URL? { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appending(path: "glance.json") }
    static func read() -> Glance { file.flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Glance.self, from: $0) } ?? Glance() }
    func write() { if let f = Self.file, let d = try? JSONEncoder().encode(self) { try? d.write(to: f, options: .atomic) } }

    /// One line for each day: the ones about to fade take turns.
    func ask(on day: Int) -> Ask? {
        let due = asks.filter { $0.due <= day }, pool = due.isEmpty ? asks : due
        return pool.isEmpty ? nil : pool[day % pool.count]
    }
}
