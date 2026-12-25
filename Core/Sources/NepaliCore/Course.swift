import Foundation

/// A line of the family course. Where a relative is spoken to, `{elder}` stands for the learner's own word.
public struct CourseLine: Codable, Hashable, Sendable {
    public var id: String?, ne: String, ro: String, en: String
    /// word, chunk, or term for the word a relative is called by.
    public var kind: String?
    /// "me" or "them", inside a call.
    public var who: String?
    public var isMine: Bool { who == "me" }
    public init(id: String? = nil, ne: String, ro: String, en: String, kind: String? = nil, who: String? = nil) { self.id = id; self.ne = ne; self.ro = ro; self.en = en; self.kind = kind; self.who = who }
}

/// One of the twelve calls: what it teaches, and how it goes the first and the second time.
public struct Lesson: Codable, Sendable {
    public struct Sound: Codable, Sendable { public var words: [String], note: String }
    public struct Swap: Codable, Sendable { public var ask: String, options: [String], right: Int, why: String }
    public var n: Int, title: String, can: String
    public var say: [CourseLine], hear: [CourseLine], call: [CourseLine], again: [CourseLine]
    public var point: String, note: String, sound: Sound?, swaps: [Swap]?
}

/// Someone a learner may want to talk to, with the words families use for them.
public struct Relative: Codable, Sendable, Identifiable {
    public var id: String, label: String, age: String?, face: String
    /// A pattern that an answer has to hold before the app believes it named this person.
    public var clue: String
    public var ask: String, hint: String, words: [Naming]
}

/// The course that starts with the learner's own family.
public struct Course: Codable, Sendable {
    public struct Step: Codable, Sendable { public var name: String, what: String }
    public struct Question: Codable, Sendable { public var ask: String, vague: String?, chips: [String] }
    public struct Choice: Codable, Hashable, Sendable, Identifiable { public var id: String, text: String }
    public var version: String, steps: [Step], first: Int, recall: Int, ready: [Int], men: [String]
    public var units: [Lesson], asks: [String: Question], who: [Relative]
    public var wants: [Choice], knows: [Choice], purposes: [Choice], topics: [String: Int], notReady: [String: String]

    public static let shared: Course = {
        do { return try JSONDecoder().decode(Course.self, from: Data(contentsOf: Bundle.module(named: "course"))) }
        catch { fatalError("course.json can't be read: \(error)") }
    }()
    public subscript(n: Int) -> Lesson { units.first { $0.n == n }! }
    public func relative(_ id: String?) -> Relative { who.first { $0.id == id ?? "nobody" } ?? who.last! }
}

/// What the learner calls the person on the call: picked, typed, or nothing yet.
public struct Callword: Hashable, Sendable {
    public var ne: String, ro: String, isTyped: Bool
    public init(ne: String, ro: String, isTyped: Bool = false) { self.ne = ne; self.ro = ro; self.isTyped = isTyped }
    /// From what is remembered: the id of a known word, the learner's own text, or one of the two answers that aren't a word.
    public init?(_ value: String?, for r: Relative) {
        guard let v = value, v != Asking.unsure, v != Asking.nobody, !v.isEmpty else { return nil }
        if let w = r.words.first(where: { $0.id == v }) { self.init(ne: w.ne, ro: w.ro) } else { self.init(ne: v, ro: v, isTyped: true) }
    }
    var endsInLatin: Bool { isTyped && !(ne.unicodeScalars.last.map { (0x0900...0x097F).contains($0.value) } ?? false) }
}

/// A line as this learner sees, hears and says it.
public struct Spoken: Hashable, Sendable {
    public var id: String?, ne: String, ro: String, en: String
    /// What the English leaves out of its first sentence, for a small note.
    public var more: String
    /// The recording to play and to compare with. Nobody recorded a typed word, so there it's the line without it.
    public var sound: String
    public var tiles: [[String]] { Item.words(ne, ro) }
    public var line: Line { Line(ne: ne, ro: ro, en: en) }
}

public extension CourseLine {
    static let elder = "{elder}"
    /// The line with the learner's word in it, or without any word rather than with a guessed one.
    func spoken(_ w: Callword?) -> Spoken {
        func put(_ text: String, _ v: String?) -> String {
            guard text.contains(Self.elder) else { return text.cleared }
            guard let v else { return text.replacing(#" ?\{elder\}"#, "").cleared }
            // a । after Latin letters reads as an l
            return (w!.endsInLatin ? text.replacingOccurrences(of: Self.elder + "।", with: Self.elder + ".") : text).replacingOccurrences(of: Self.elder, with: v).cleared
        }
        let short = en.gloss, rest = kind == nil ? "" : String(en.dropFirst(short.count)).replacing(#"^[^A-Za-z0-9_]+"#, "")
        let plain = ne.contains(Self.elder) ? put(ne, nil) : ne, full = put(ne, w?.ne)
        return Spoken(id: id, ne: full, ro: put(ro, w?.ro), en: (kind == nil ? en : short).capitalisedFirst, more: rest, sound: w?.isTyped == true && ne.contains(Self.elder) ? plain : full)
    }
    /// Its sentences, when the Nepali, the sounds and the English have the same number of them.
    var sentences: [CourseLine] {
        func cut(_ t: String, _ p: String) -> [String] { let a = t.matches(p).map { $0.trimmingCharacters(in: .whitespaces) }; return a.isEmpty ? [t] : a }
        let a = cut(ne, "[^।?!]+[।?!]?"), b = cut(ro, "[^.?!]+[.?!]?"), c = cut(en, "[^.?!]+[.?!]?")
        guard a.count == b.count, a.count == c.count else { return [self] }
        return a.indices.map { CourseLine(ne: a[$0], ro: b[$0], en: c[$0], who: who) }
    }
}

public extension Lesson {
    /// A call's line in the pieces the learner has: "नमस्ते {elder}। सन्चै हुनुहुन्छ?" is two of them. The same Nepali always gets the same English.
    func parts(_ l: CourseLine, _ w: Callword?) -> [CourseLine] {
        l.sentences.map { p in
            guard let x = (say + hear).first(where: { $0.ne.bareNepali == p.ne.bareNepali }) else { return p }
            var q = p
            if x.id == "namaste", p.ne.contains(CourseLine.elder), w != nil { q.en = (p.en.lowercased().contains("bye") ? "Goodbye" : "Hello") + ", with your word for them." }
            else if x.kind != "word" { let e = x.en.gloss.capitalisedFirst; q.en = e.last.map { ".?!".contains($0) } ?? true ? e : e + "." }
            return q
        }
    }
    /// The line of this unit that a piece of a call is.
    func id(of p: CourseLine) -> String? {
        let t = p.ne.replacing(#" ?\{elder\}"#, "").unmarked.trimmingCharacters(in: .whitespaces)
        return say.first { $0.ne.unmarked == t }?.id
    }
    /// A whole call as single turns: what they say in one go, and each piece that is the learner's.
    func turns(_ lines: [CourseLine], _ w: Callword?) -> [CourseLine] { lines.flatMap { $0.isMine ? parts($0, w) : [$0] } }

    /// New lines are spread over the sittings, in the order the call needs them: a few, then what the first call still lacks, then the rest.
    func deal(first n: Int) -> [[CourseLine]] {
        func mine(_ l: [CourseLine]) -> [String] { l.filter(\.isMine).flatMap { parts($0, nil) }.compactMap { id(of: $0) } }
        let inCall = Set(mine(call)); var seen = Set<String>()
        let ids = (mine(call + again) + say.filter { $0.kind != "term" }.compactMap(\.id)).filter { seen.insert($0).inserted }
        let a = ids.filter(inCall.contains)
        return [Array(a.prefix(n)), Array(a.dropFirst(n)), ids.filter { !inCall.contains($0) }].map { $0.map { i in say.first { $0.id == i }! } }
    }
    /// A greeting always goes with the word for the person greeted.
    func greeting(_ x: CourseLine, _ w: Callword?) -> CourseLine {
        guard x.id == "namaste" else { return x }
        var y = x; y.ne += " {elder}।"; y.ro += " {elder}."; if w != nil { y.en = "hello, with your word for them. The younger person says it first" }
        return y
    }
    /// The call in five short pieces to understand, what they say first.
    func pieces(_ w: Callword?) -> [CourseLine] {
        var seen = Set<String>()
        let all = call.flatMap { parts($0, w) }.filter { seen.insert($0.ne.replacing(#" ?\{elder\}"#, "")).inserted }
        return Array((all.filter { !$0.isMine } + all.filter(\.isMine)).prefix(5))
    }
    /// Is this the line to say something about the unit's sound with? The one that holds both of its words, or any that holds one when none holds both.
    func teachesSound(_ x: CourseLine) -> Bool {
        guard let s = sound else { return false }
        return s.words.allSatisfy(x.ne.contains) || (s.words.contains(where: x.ne.contains) && !say.contains { y in s.words.allSatisfy(y.ne.contains) })
    }
}

extension String {
    func replacing(_ pattern: String, _ with: String) -> String { replacingOccurrences(of: pattern, with: with, options: .regularExpression) }
    func matches(_ pattern: String) -> [String] {
        guard let r = try? NSRegularExpression(pattern: pattern) else { return [] }
        let s = self as NSString; return r.matches(in: self, range: NSRange(location: 0, length: s.length)).map { s.substring(with: $0.range) }
    }
    func has(_ pattern: String) -> Bool { range(of: pattern, options: .regularExpression) != nil }
    /// A slot the course hasn't been given a word for yet.
    var cleared: String { replacing(#"\{\w+\}"#, "…") }
    var unmarked: String { replacing("[।?!]", "") }
    var bareNepali: String { replacing(#" ?\{elder\}"#, "").replacing(#"[।?!.,\s]"#, "") }
    /// The first sentence of an English meaning.
    var gloss: String { replacing(#"(?s)(?:(?<=[.?!])\s|\. ).*$"#, "").replacing(", with respect$", "") }
    var capitalisedFirst: String { prefix(1).uppercased() + dropFirst() }
}

extension Bundle {
    /// A data file that comes with this package.
    static func module(named n: String) -> URL { Bundle.module.url(forResource: n, withExtension: "json")! }
}
