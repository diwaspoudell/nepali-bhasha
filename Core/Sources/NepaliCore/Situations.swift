import Foundation

/// A moment with somebody: tea in her kitchen, dinner, the shop. What happens in it is the same for everyone. When it comes, and how much help
/// there is, follows from what the learner can do. The content is made in design/scenes/scenes.js, and tools/export.mjs brings it here.
public struct Situation: Decodable, Sendable, Identifiable, Equatable {
    public struct Who: Decodable, Sendable, Equatable { public var voice: Voices.Role, they: String, them: String }
    public enum Look: String, Decodable, Sendable { case rest, ask, glad }
    /// One time the learner says something.
    public struct Turn: Decodable, Sendable, Equatable {
        /// What they say first. Nil when it's the learner who begins.
        public var them: String?
        /// The lines that fit, by name. Several when it's the learner's own truth.
        public var say: [String]
        public var cue: String
        /// What the answer could be, in English, the fitting one first.
        public var means: [String]
        public var back: String?, pic: Look?
        /// Nothing to smile about.
        public var grave: Bool
        /// The learner shows something with the camera.
        public var camera: Bool
        /// What they say to each kind of answer, where it isn't `back`. `sad`: kinds that nobody smiles about. `skip`: kinds that settle the next turn too. `asks`: kinds that they ask back about, and wait. `as`: which of the course's lines a kind counts for.
        public var re: [String: String], sad: [String], skip: [String], asks: [String], `as`: [String: String]
        /// Where Meaning keeps the kinds of answer that make sense here.
        public var meaning: String { camera ? say[0] : them ?? say[0] }
    }
    public var id: String, title: String, where_: String, who: Who
    /// How much there is to follow, and whether the learner answers (1) or leads (3).
    public var listen: Int, lead: Int, order: Int
    /// Another scene that is too much like this one to come right before it.
    public var like: String?
    /// This person can be someone of the learner's own family, so who they are is asked.
    public var asks: Bool
    public var pics: [String: String], turns: [Turn]
    /// What they end on: the first of these that the learner can't answer yet.
    public var open: [String]
    public func picture(_ l: Look) -> String { pics[l.rawValue]! }
    private enum CodingKeys: String, CodingKey { case id, title, where_ = "where", who, listen, lead, order, like, asks, pics, turns, open }
}

/// Something people want to be able to do, and the lines it takes: one of each group.
public struct Ability: Decodable, Sendable, Identifiable, Equatable { public var id: String, can: String, lines: [[String]], needs: [String] }

/// How much is new at once. A judgement: no study gives a number.
public enum Speed: String, Codable, Sendable, CaseIterable, Identifiable {
    case relaxed, steady, fast
    public var id: String { rawValue }
    public var name: String { rawValue.capitalisedFirst }
}

/// Everything the scenes are made of.
public struct Situations: Decodable, Sendable {
    public var can: [Ability], speed: [String: Int], lines: [String: Line], theirs: [String: Line], first: Situation, list: [Situation]
    public static let shared: Situations = {
        do { return try JSONDecoder().decode(Situations.self, from: Data(contentsOf: Bundle.module(named: "scenes"))) } catch { fatalError("scenes.json can't be read: \(error)") }
    }()
    public subscript(id: String) -> Situation? { id == first.id ? first : list.first { $0.id == id } }
    public func ability(_ id: String) -> Ability { can.first { $0.id == id }! }
    /// Which ability a line belongs to.
    public func home(_ line: String) -> String { can.first { $0.lines.joined().contains(line) }!.id }
    /// The abilities a scene needs, in the order they come up.
    public func abilities(_ s: Situation) -> [String] { s.turns.map { home($0.say[0]) }.once }
    /// What answers each question that a scene can end on, where the course has an answer.
    static let answers = ["ate": "ate", "work": "busy", "did": "out"]
}

extension Array where Element: Hashable {
    /// Each one only the first time.
    var once: [Element] { var seen = Set<Element>(); return filter { seen.insert($0).inserted } }
}
