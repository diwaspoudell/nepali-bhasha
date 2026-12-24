import Foundation

/// A line of Nepali with how it sounds and what it means.
public struct Line: Codable, Hashable, Sendable {
    public var ne: String, ro: String, en: String
    public init(ne: String, ro: String, en: String) { self.ne = ne; self.ro = ro; self.en = en }
}

/// Something a learner can own: a word, the phrase it grows into, or the whole sentence.
public struct Item: Codable, Hashable, Sendable, Identifiable {
    public enum Level: Int, Codable, Comparable, Sendable, CaseIterable {
        case word, phrase, sentence
        public static func < (a: Level, b: Level) -> Bool { a.rawValue < b.rawValue }
    }
    public var id: String, scene: String, family: String, level: Level
    public var ne: String, ro: String, en: String
    /// What the learner is asked to do, in English.
    public var ask: String
    /// Items that must hold before this one may appear.
    public var need: [String]
    /// The parts of a longer line, each with its meaning.
    public var pieces: [[String]]?
    public var note: String?
    /// The sounds a word is built from, each with its romanisation.
    public var sounds: [[String]]?
    /// Set on the one item that is about catching fares by ear.
    public var fares: [Int]?

    public var isListening: Bool { fares != nil }
    public var line: Line { Line(ne: ne, ro: ro, en: en) }

    /// What the line is built from on screen: sounds for a word, words for anything longer.
    public var tiles: [[String]] {
        if level == .word, let sounds { return sounds }
        return Item.words(ne, ro)
    }
    public static func words(_ ne: String, _ ro: String) -> [[String]] {
        let a = split(ne), b = split(ro)
        return a.enumerated().map { [$1, $0 < b.count ? b[$0] : ""] }
    }
    static func split(_ s: String) -> [String] {
        String(s.unicodeScalars.filter { !"।?,!.".unicodeScalars.contains($0) }).split(whereSeparator: \.isWhitespace).map(String.init)
    }
}

/// What a dinner is about. With others, whether she calls you guest or family. At home, whether she stays in Nepali.
public struct Score: Codable, Hashable, Sendable {
    public var low: String, high: String, what: String, close: String, far: String, closeEnd: String, farEnd: String, tip: String
}
public struct Cover: Codable, Hashable, Sendable, Identifiable {
    public var id: String, word: String, ro: String, title: String, line: String, paper: String, ink: String, playable: Bool
}
public struct SeatQuestion: Codable, Hashable, Sendable { public var asked: Line, answer: Line, other: Line }
public struct Purchase: Codable, Hashable, Sendable { public var ne: String, en: String, price: Int }
public struct Thing: Codable, Hashable, Sendable { public var ne: String, ro: String, en: String, sentence: Line }
public struct PhrasebookLine: Codable, Hashable, Sendable {
    public var ne: String, ro: String, en: String, keys: [String]
    public var line: Line { Line(ne: ne, ro: ro, en: en) }
}

/// The whole course. New lessons are new entries, so they join after what someone already knows.
public struct Content: Codable, Sendable {
    public var items: [Item], covers: [Cover], seat: [SeatQuestion], can: [String: String], want: [String: String]
    public var hundreds: [String: [String]], moods: [String], buys: [Purchase], lines: [String: Line]
    public var terms: [Asking]
    /// How the app's own words change for a dinner in the learner's own family: what to find, and what to put there.
    public var own: [[String]], score: [String: Score]
    public var things: [Thing], film: [String], phrasebook: [PhrasebookLine], credit: String

    public static let shared: Content = {
        do { return try JSONDecoder().decode(Content.self, from: Data(contentsOf: Bundle.module.url(forResource: "content", withExtension: "json")!)) }
        catch { fatalError("content.json can't be read: \(error)") }
    }()

    public subscript(id: String) -> Item? { items.first { $0.id == id } }

    /// A fare in words, for fares from 400 to 1,000 in fifties.
    public func fare(_ n: Int) -> Line {
        if n == 1000 { return Line(ne: "एक हजार।", ro: "ek hajār.", en: "1000.") }
        let h = hundreds[String(n / 100)] ?? ["", ""], half = n % 100 != 0
        return Line(ne: h[0] + " सय" + (half ? " पचास" : "") + "।", ro: h[1] + " say" + (half ? " pachās" : "") + ".", en: "\(n).")
    }
}

public extension Int {
    /// ५०० rather than 500.
    var nepali: String { String(String(self).map { $0.isNumber ? Array("०१२३४५६७८९")[$0.wholeNumberValue!] : $0 }) }
}
