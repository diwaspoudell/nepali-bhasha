import Foundation

/// What someone meant, whatever words they used. The listening model writes down what it heard, and Resources/meaning.json says which stems belong to which idea
/// and which ideas make which kind of answer to a turn. tools/meaning/meaning.py does the same in Python, and the tests compare the two.
/// It never says that something was wrong. What it can't place is just not placed.
public final class Meaning: @unchecked Sendable { // NSRegularExpression may be used from anywhere once it's made, and nothing here changes
    struct Rule { var kind: String, isSure: Bool, fits: NSRegularExpression }
    private struct File: Decodable { var small: String, ideas: [String: String], turns: [String: [[String]]] }
    public let kinds: [String: [String]]
    /// Never shown and never said: nobody has checked them. Ways of answering that are known word for word, for each turn and kind. They're compared by sound, because the listening writes short words down wrongly at times.
    private let ways: [String: [String: [String]]]
    private let turns: [String: [Rule]], small: Set<String>, known: NSRegularExpression
    /// Every stem there is, long enough to be told from another, and whether it has to be the whole word.
    private let stems: [(letters: [Unicode.Scalar], text: String, isWhole: Bool)]

    public static let shared: Meaning = { do { return try Meaning(Data(contentsOf: Bundle.module(named: "meaning")), ways: Data(contentsOf: Bundle.module(named: "ways"))) } catch { fatalError("meaning.json can't be read: \(error)") } }()

    init(_ d: Data, ways w: Data) throws {
        ways = try JSONDecoder().decode([String: [String: [String]]].self, from: w)
        let f = try JSONDecoder().decode(File.self, from: d)
        func one(_ stems: String) -> String {
            let s = Set(stems.split(separator: " ").map(String.init).map { x -> String in
                let isWhole = x.hasSuffix("="), w = Self.plain(x.replacing("=", with: "").replacing("_", with: " ")).trimmingCharacters(in: .whitespaces); return isWhole ? w : w + "[^ ]*"
            })
            return "(?: (?:" + s.sorted { ($0.unicodeScalars.count, $0) > ($1.unicodeScalars.count, $1) }.joined(separator: "|") + ")(?= ))"
        }
        let ideas = f.ideas.mapValues(one)
        small = Set(Self.plain(f.small).split(separator: " ").map(String.init))
        var all: [String: Bool] = [:] // a stem, and whether it's a whole word
        for x in f.ideas.values.flatMap({ $0.split(separator: " ").map(String.init) }) {
            let w = Self.plain(x.replacing("=", with: "").replacing("_", with: " ")).trimmingCharacters(in: .whitespaces), isWhole = x.hasSuffix("=")
            if !w.contains(" "), w.unicodeScalars.count > (small.contains(w) ? 2 : 3) { all[w] = isWhole && all[w] != false }
        }
        for w in small where w.unicodeScalars.count > 2 && all[w] == nil { all[w] = true }
        stems = all.map { (letters: Array($0.key.unicodeScalars), text: $0.key, isWhole: $0.value) }.sorted { a, b in a.letters.map(\.value).lexicographicallyPrecedes(b.letters.map(\.value)) } // where two are as near and as long, the first one
        known = try NSRegularExpression(pattern: "(?:" + ideas.values.sorted().joined(separator: "|") + ")")
        turns = try f.turns.mapValues { try $0.map { r in
            Rule(kind: r[0], isSure: r[1] == "sure", fits: try NSRegularExpression(pattern: ideas.reduce(r[2]) { $0.replacing("<\($1.key)>", with: $1.value) }))
        } }
        kinds = turns.mapValues { $0.map(\.kind).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }
    }

    private static let nch = try! NSRegularExpression(pattern: "\\u0928\\u094d?[\\u091a\\u091c]([\\u0948\\u092f])"), ni = try! NSRegularExpression(pattern: " (हजुर|तपाइ)(ले|लाइ|को)? (?:न|नै|मि) $")
    /// One spelling for what sounds the same, no marks, one space between words and at both ends. The listening writes some vowels twice, and नि at the end of a question in three ways.
    static func plain(_ s: String) -> String {
        var out = String.UnicodeScalarView(), last: Unicode.Scalar = " "
        out.append(" ")
        for u in s.unicodeScalars {
            var c: Unicode.Scalar? = u
            switch u {
            case "ई": c = "इ"; case "\u{940}": c = "\u{93f}"; case "ऊ": c = "उ"; case "\u{942}": c = "\u{941}"; case "श", "ष": c = "स"; case "ब": c = "व"; case "ण", "ङ", "ञ": c = "न"
            case "\u{901}", "\u{902}": c = nil
            case "।", "?", "!", ",", ".", "-", "\u{200c}", "\u{200d}", "\n", "\t": c = " "
            default: break
            }
            guard let c else { continue }
            if c == last, c == " " || c == "\u{93e}" || c == "\u{93f}" || c == "\u{941}" || (0x947...0x94c).contains(c.value) { continue }
            out.append(c); last = c
        }
        if last != " " { out.append(" ") }
        // the same patterns as in Python, letter for letter: a Swift pattern would take a consonant and its mark for one sign
        let one = Self.nch.stringByReplacingMatches(in: String(out), range: NSRange(location: 0, length: String(out).utf16.count), withTemplate: "न्च$1")
        return Self.ni.stringByReplacingMatches(in: one, range: NSRange(location: 0, length: one.utf16.count), withTemplate: " $1$2 नि ")
    }

    /// Letters the listening takes for one another. Such a change costs half, and so does a vowel or a breath too many or too few.
    private static let near = ["कखगघ", "चछजझस", "टठडढतथदध", "पफवभउओ", "नम", "यइएै", "रलड", "ािेैौोुृ", "हअ"].map { Set($0.unicodeScalars) }, soft = Set("ािेैौोुृ्ःयहअ".unicodeScalars)
    private static func swap(_ a: Unicode.Scalar, _ b: Unicode.Scalar) -> Double { a == b ? 0 : near.contains { $0.contains(a) && $0.contains(b) } ? 0.5 : 1 }
    private static func extra(_ a: Unicode.Scalar) -> Double { soft.contains(a) ? 0.5 : 1 }
    /// What it takes to turn the stem into the word, or into the beginning of it.
    private static func off(_ stem: [Unicode.Scalar], _ word: [Unicode.Scalar], isWhole: Bool) -> Double {
        var p = [0.0]; for y in word { p.append(p.last! + extra(y)) }
        for x in stem {
            var q = [p[0] + extra(x)]
            for (j, y) in word.enumerated() { q.append(min(p[j + 1] + extra(x), q[j] + extra(y), p[j] + swap(x, y))) }
            p = q
        }
        return isWhole ? p.last! : p.min()!
    }
    /// The known stem that a word nobody knows is nearest to, if it's near enough.
    private func mend(_ w: String) -> String {
        let letters = Array(w.unicodeScalars), rest = String(String.UnicodeScalarView(letters.dropFirst()))
        if letters.first == "अ", letters.count > 3, Self.fits(known, " \(rest) ") { return "अ \(rest)" } // अँ runs into the next word at times
        var best = (cost: Self.far.nextUp, count: 0, text: w)
        for s in stems { let c = Self.off(s.letters, letters, isWhole: s.isWhole) / Double(s.letters.count), n = s.letters.count; if (c, -n) < (best.cost, -best.count) { best = (c, n, s.text) } }
        return best.cost <= Self.far ? best.text : w
    }
    /// Tried from 0.13 to 0.26: more than this, and answers that make no sense start to pass.
    static let far = 0.17
    /// Which kind of answer to this turn that is, or nil when it's none that anyone here can place.
    public func kind(of said: String, in turn: String) -> String? {
        let t = Self.plain(said); guard t.count > 1, let rules = turns[turn] else { return nil }
        let words = t.split(separator: " ").map(String.init), isOdd = words.map { !small.contains($0) && !Self.fits(known, " \($0) ") }
        func fits(_ t: String, isStrange: Bool) -> String? { rules.first { ($0.isSure || !isStrange) && Self.fits($0.fits, t) }?.kind }
        if let k = fits(t, isStrange: isOdd.contains(true)) { return k }
        guard isOdd.contains(true) else { return nil }
        let mended = zip(words, isOdd).map { $1 ? mend($0) : $0 }
        return fits(" \(mended.joined(separator: " ")) ", isStrange: mended.joined(separator: " ").split(separator: " ").map(String.init).contains { !small.contains($0) && !Self.fits(known, " \($0) ") })
    }
    /// Did they say the whispered line after it, more or less, or something of their own?
    func repeats(_ said: String, _ line: String) -> Bool {
        let a = Array(Self.plain(line).unicodeScalars), b = Array(Self.plain(said).unicodeScalars); return Self.off(a, b, isWhole: true) / Double(max(a.count, b.count)) < 0.45
    }
    /// What came of listening to one answer.
    public enum Heard: Equatable, Sendable {
        case meant(String, said: String)
        /// Someone said something, and nobody here can place it. That's on us.
        case unplaced(said: String)
        case nothing
    }
    /// From the listening itself: first by what it wrote down, then by the sound of the ways that are known. `more` are lines of this very learner, like hello with their word, and the kind each belongs to.
    public func heard(_ t: Catching.Trace, in turn: String, more: [String: String] = [:]) -> Heard {
        let said = t.said
        if let k = kind(of: said, in: turn) { return .meant(k, said: said) }
        var known = more; for (k, w) in ways[turn] ?? [:] { for x in w { known[x] = k } }
        if let best = Catching.rank(known.keys, in: t).first, best.perLetter <= Self.limit, best.line.unicodeScalars.count >= 9 || best.total <= t.silence { return .meant(known[best.line]!, said: said) }
        return said.isEmpty ? .nothing : .unplaced(said: said)
    }
    /// Tried on 924 spoken answers with 1 to 3: from 2 on hardly anything known is missed, and none of 1,140 answers that make no sense got through because of it.
    static let limit = 2.0
    private static func fits(_ r: NSRegularExpression, _ s: String) -> Bool { r.firstMatch(in: s, range: NSRange(location: 0, length: s.utf16.count)) != nil }
}

public extension Catching.Trace {
    /// What the model would write down, as it is: the likeliest piece of each moment.
    var said: String {
        let all = Catching.Pieces.shared.all; var out = "", last = -1
        for t in 0..<moments {
            let row = logs[t * pieces..<(t + 1) * pieces], k = row.firstIndex(of: best[t])! - row.startIndex
            if k != last, k < all.count { out += all[k] }
            last = k
        }
        return out.replacing("▁", with: " ").trimmingCharacters(in: .whitespaces)
    }
}
