import Foundation

/// What someone meant, whatever words they used. The listening model writes down what it heard, and Resources/meaning.json says which stems belong to which idea
/// and which ideas make which kind of answer to a turn. tools/meaning/meaning.py does the same in Python, and the tests compare the two.
/// It never says that something was wrong. What it can't place is just not placed.
public final class Meaning: @unchecked Sendable { // NSRegularExpression may be used from anywhere once it's made, and nothing here changes
    struct Rule { var kind: String, isSure: Bool, fits: NSRegularExpression }
    private struct File: Decodable { var small: String, ideas: [String: String], turns: [String: [[String]]] }
    public let kinds: [String: [String]]
    private let turns: [String: [Rule]], small: Set<String>, known: NSRegularExpression

    public static let shared: Meaning = { do { return try Meaning(Data(contentsOf: Bundle.module(named: "meaning"))) } catch { fatalError("meaning.json can't be read: \(error)") } }()

    init(_ d: Data) throws {
        let f = try JSONDecoder().decode(File.self, from: d)
        func one(_ stems: String) -> String {
            let s = Set(stems.split(separator: " ").map { x -> String in
                let isWhole = x.hasSuffix("="), w = Self.plain(x.replacing("=", "").replacing("_", " ")).trimmingCharacters(in: .whitespaces); return isWhole ? w : w + "[^ ]*"
            })
            return "(?: (?:" + s.sorted { ($0.unicodeScalars.count, $0) > ($1.unicodeScalars.count, $1) }.joined(separator: "|") + ")(?= ))"
        }
        let ideas = f.ideas.mapValues(one)
        small = Set(Self.plain(f.small).split(separator: " ").map(String.init))
        known = try NSRegularExpression(pattern: "(?:" + ideas.values.sorted().joined(separator: "|") + ")")
        turns = try f.turns.mapValues { try $0.map { r in
            Rule(kind: r[0], isSure: r[1] == "sure", fits: try NSRegularExpression(pattern: ideas.reduce(r[2]) { $0.replacing("<\($1.key)>", with: $1.value) }))
        } }
        kinds = turns.mapValues { $0.map(\.kind).reduce(into: []) { if !$0.contains($1) { $0.append($1) } } }
    }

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
        return String(out).replacing(/न्?[चज](?<v>[\u{948}य])/.matchingSemantics(.unicodeScalar)) { "न्च\($0.output.v)" }
            .replacing(/\ (?<who>हजुर|तपाइ)(?<end>ले|लाइ|को)? (?:न|नै|मि) $/.matchingSemantics(.unicodeScalar)) { " \($0.output.who)\($0.output.end ?? "") नि " }
    }

    /// Which kind of answer to this turn that is, or nil when it's none that anyone here can place.
    public func kind(of said: String, in turn: String) -> String? {
        let t = Self.plain(said); guard t.count > 1, let rules = turns[turn] else { return nil }
        let isStrange = t.split(separator: " ").contains { !small.contains(String($0)) && !Self.fits(known, " \($0) ") }
        return rules.first { ($0.isSure || !isStrange) && Self.fits($0.fits, t) }?.kind
    }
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
