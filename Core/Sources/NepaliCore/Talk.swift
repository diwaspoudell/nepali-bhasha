import Foundation

/// A free talk with someone in the family. A model on the phone makes up what they say; this file holds everything around it, so that it can be tested without the model:
/// what the model is given, which reply is thrown out and what goes on the record. tools/talk does the same in Python, and the tests compare the two.
public struct TalkTurn: Codable, Sendable, Equatable {
    public var isLearner: Bool
    /// What was heard or said, in Nepali (a learner may mix in English).
    public var text: String
    /// What the model took a learner's line to mean, and what it decided to answer. Both in English, on the reply.
    public var means: String?, english: String?
    public init(learner text: String) { isLearner = true; self.text = text }
    public init(reply text: String, means: String, english: String) { isLearner = false; self.text = text; self.means = means; self.english = english }
}

/// One message to the model. `fromModel` is its own part of the examples and the talk so far.
public struct Part: Codable, Sendable, Equatable { public var fromModel: Bool, text: String; public init(_ text: String, fromModel: Bool = false) { self.text = text; self.fromModel = fromModel } }

/// What goes to the model for one answer.
public struct Request: Sendable, Equatable { public var system: String, messages: [Part], warmth: Double, most: Int }

public struct Fault: Codable, Sendable, Equatable { public var weight: Int, what: String }

public final class TalkRules: @unchecked Sendable { // nothing here changes once it's read
    public struct Person: Decodable, Sendable { public var says, who, how, others: String; public var always, wants: [String]; var show: [[String]] }
    struct File: Decodable { var version: String, people: [String: Person], places: [Place], says, names, calls: [String: String], bonds: [String: [String]], rules, plan, enter, first, day, remember, pass, teach, say, easy, pick, lost, again: String, levels: [String: String], dull: [String], phrases, glossary: [[String]], hindi, book, stems, helps, tails, ends: [String], third, later: String, small, keep: [String] }
    /// Whom a verb form speaks of.
    struct Tags: OptionSet { let rawValue: Int; static let i = Tags(rawValue: 1), we = Tags(rawValue: 2), low = Tags(rawValue: 4), timi = Tags(rawValue: 8), tapai = Tags(rawValue: 16), they = Tags(rawValue: 128), order = Tags(rawValue: 256), nobody = Tags(rawValue: 512) }

    public static let shared: TalkRules = {
        let text = { (n: String) in try String(contentsOf: Bundle.module.url(forResource: n, withExtension: "txt")!, encoding: .utf8) }
        do { return try TalkRules(Data(contentsOf: Bundle.module(named: "talk")), words: text("words"), english: text("english")) } catch { fatalError("talk.json can't be read: \(error)") }
    }()
    let file: File, forms: [String: Tags], words: Set<String>, english: Set<String>
    private let bags: [Set<String>], weight: [String: Double], rare: Double, stems: Set<String>, hindi: Set<String>, small: Set<String>, dull: Set<String>, lost: NSRegularExpression, third: NSRegularExpression, later: NSRegularExpression
    public var version: String { file.version }
    public var people: [String: Person] { file.people }
    public var places: [Place] { file.places }

    init(_ d: Data, words w: String, english e: String) throws {
        english = Set(e.split(separator: "\n").map(String.init))
        file = try JSONDecoder().decode(File.self, from: d)
        var f: [String: Tags] = [:], all: Set<String> = []
        for line in w.split(separator: "\n") {
            let p = line.split(separator: "\t"); let word = String(p[0]); all.insert(word)
            if p.count > 1, let bits = Int(p[1], radix: 16) { f[word] = Tags(rawValue: bits) }
        }
        forms = f; words = all
        bags = file.phrases.map { Self.bag($0[0]) }
        var count: [String: Int] = [:]; for b in bags { for x in b { count[x, default: 0] += 1 } }
        let n = Double(bags.count); weight = count.mapValues { log(1 + n / (1 + Double($0))) }; rare = log(1 + n)
        stems = Set(file.stems); hindi = Set(file.hindi); small = Set(file.small); dull = Set(file.dull)
        lost = try NSRegularExpression(pattern: file.lost, options: [.caseInsensitive]); third = try NSRegularExpression(pattern: file.third); later = try NSRegularExpression(pattern: file.later)
    }

    // MARK: - Words

    /// One spelling for what sounds the same.
    public static func plain(_ s: String) -> String {
        var out = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            switch c {
            case "ी": out.append("ि"); case "ई": out.append("इ"); case "ू": out.append("ु"); case "ऊ": out.append("उ"); case "श", "ष": out.append("स"); case "ब": out.append("व"); case "ण": out.append("न")
            case "ँ", "ं", "\u{200D}", "\u{200C}", "'", "’": break
            default: out.append(c)
            }
        }
        return String(out)
    }
    /// The Nepali words of a line, as they're written.
    static func nepali(_ s: String, marks: Bool = true) -> [String] {
        var out: [String] = [], now = String.UnicodeScalarView()
        for c in s.unicodeScalars {
            let v = c.value, isIn = (0x900...0x963).contains(v) || (0x970...0x97F).contains(v) || v == 0x200D || (marks && (v == 0x200C || c == "'" || c == "’"))
            if isIn { now.append(c) } else if !now.isEmpty { out.append(String(now)); now = .init() }
        }
        if !now.isEmpty { out.append(String(now)) }
        return out
    }
    static func stem(_ w: String) -> String {
        let ends = ["ing", "'ll", "'re", "ed", "es", "'s", "s"] // the longest first
        for e in ends where w.hasSuffix(e) { let r = String(w.dropLast(e.count)); return r.isEmpty ? w : r }
        return w
    }
    static func bag(_ s: String) -> Set<String> {
        var out: Set<String> = [], now = ""
        for c in s.lowercased().unicodeScalars { if (c.value >= 97 && c.value <= 122) || c == "'" { now.unicodeScalars.append(c) } else if !now.isEmpty { out.insert(stem(now)); now = "" } }
        if !now.isEmpty { out.insert(stem(now)) }
        return out
    }

    /// Whom a verb form speaks of, also for a verb with a helper. Empty when it's no verb form we know.
    func tags(_ plainWord: String) -> Tags {
        if plainWord.isEmpty { return [] }
        if let t = forms[plainWord] { return t }
        let w = Array(plainWord.unicodeScalars), text = { (a: ArraySlice<Unicode.Scalar>) in var s = String.UnicodeScalarView(); s.append(contentsOf: a); return String(s) }
        let isStem = { (a: ArraySlice<Unicode.Scalar>) -> Bool in
            var b = a; while let l = b.last, l == "ि" || l == "्" || l == "इ" { b = b.dropLast() }
            return self.stems.contains(text(b)) || self.stems.contains(text(a))
        }
        let b = w[0] == "न" && w.count > 4 ? w[1...] : w[0...]
        for h in file.helps {
            let k = Array(h.unicodeScalars); var i = b.startIndex + 1
            while i + k.count <= b.endIndex { if b[i..<i + k.count].elementsEqual(k), let t = forms[text(b[i...])], isStem(b[..<i]) { return t }; i += 1 }
        }
        for h in ["नु", "न"] {
            let k = Array(h.unicodeScalars); var i = 2
            while i + k.count <= w.count, !w[i..<i + k.count].elementsEqual(k) { i += 1 }
            if i + k.count <= w.count, forms[text(w[(i + k.count)...])] != nil {
                var a = w[..<i]; while let l = a.last, l == "ि" || l == "्" || l == "इ" { a = a.dropLast() }
                if stems.contains(text(a)) { return .nobody }
            }
        }
        return []
    }
    func isKnown(_ word: String) -> Bool {
        let w = Self.plain(word); if words.contains(w) || !tags(w).isEmpty { return true }
        let n = w.unicodeScalars.count
        return file.tails.contains { t in let k = t.unicodeScalars.count; return n > k + 1 && w.hasSuffix(scalars: t) && words.contains(w.dropping(scalars: k)) }
    }

    /// An English word in Nepali letters, with or without a Nepali ending: normal at home (टेन्सनले).
    func isEnglish(_ w: String) -> Bool {
        let n = w.unicodeScalars.count
        return english.contains(Self.englishKey(w)) || file.ends.contains { t in let k = t.unicodeScalars.count; return n > k + 2 && w.hasSuffix(scalars: t) && english.contains(Self.englishKey(w.dropping(scalars: k))) }
    }
    /// What's stable when people write an English word in Nepali. The same as key() in tools/talk/english.py.
    static func englishKey(_ w: String) -> String {
        let cons: [(String, Character)] = [("कखक़", "k"), ("गघ", "g"), ("चछ", "c"), ("जझ", "j"), ("टठतथ", "t"), ("डढदध", "d"), ("पफ", "p"), ("बभव", "b"), ("म", "m"), ("नणङञ", "n"), ("र", "r"), ("ल", "l"), ("सशष", "s"), ("ह", "h"), ("य", "y")]
        let signs: [(String, Character)] = [("ा", "a"), ("िी", "i"), ("ुू", "u"), ("ेै", "e"), ("ोौ", "o")], own: [(String, Character)] = [("अआ", "a"), ("इई", "i"), ("उऊ", "u"), ("एऐ", "e"), ("ओऔ", "o")]
        let find = { (c: Unicode.Scalar, t: [(String, Character)]) in t.first { $0.0.unicodeScalars.contains(c) }?.1 }
        let u = Array(w.unicodeScalars); var o: [Character] = []
        for (i, c) in u.enumerated() {
            if let k = find(c, cons) { o.append(k); if i + 1 < u.count { if let v = find(u[i + 1], signs) { o.append(v) } else if u[i + 1] != "्" { o.append("a") } } }
            else if let v = find(c, own) { o.append(v) } else if c == "ं" || c == "ँ", i + 1 < u.count { o.append("n") }
        }
        var a: [Character] = [], i = 0 // ya after a consonant is a flat a
        while i < o.count { if o[i] == "y", i + 1 < o.count, o[i + 1] == "a", let b = a.last, "kgcjtdpbmnrlsh".contains(b) { a.append("a"); i += 2 } else { a.append(o[i]); i += 1 } }
        var d: [Character] = []; for c in a where d.last != c { d.append(c) }
        return d.isEmpty ? "" : String(d[0]) + String(d.dropFirst().filter { $0 != "a" })
    }

    // MARK: - What the model is given

    /// The phrases whose meaning is nearest to this English answer.
    func near(_ english: String, _ n: Int = 10) -> [[String]] {
        var got: [Int] = []; let w = { (x: String) in self.weight[x] ?? self.rare }
        for s in Self.sentences(english) {
            let q = Self.bag(s), all = q.map(w).reduce(0, +)
            let score = bags.map { b -> Double in let m = b.map(w).reduce(0, +); return q.intersection(b).map(w).sorted().reduce(0, +) / ((m == 0 ? 1 : m) * (all == 0 ? 1 : all)).squareRoot() }
            let order = score.indices.sorted { a, b in let x = (score[a] * 1e8).rounded(), y = (score[b] * 1e8).rounded(); return x == y ? a < b : x > y }
            for i in order.prefix(max(3, n / 2)) where !got.contains(i) { got.append(i) }
        }
        return got.prefix(n).map { file.phrases[$0] }
    }
    static func sentences(_ s: String) -> [String] {
        var out: [String] = [], now = "", wasEnd = false
        for c in s { if c.isWhitespace, wasEnd { if !now.isEmpty { out.append(now) }; now = ""; continue }; now.append(c); wasEnd = ".?!".contains(c) }
        if !now.isEmpty { out.append(now) }
        return out
    }
    /// The harder words of what the learner said, with their meaning.
    func words(in nepali: String) -> [[String]] {
        let ws = Self.nepali(nepali, marks: false).map(Self.plain), line = ws.joined(separator: " ")
        return file.glossary.filter { g in let p = Self.plain(g[0]); return ws.contains { $0 == p || (p.unicodeScalars.count > 3 && $0.hasPrefix(scalars: p)) } || (g[0].contains(" ") && line.contains(p)) }
    }
    /// Which Nepali words to use for the things in an English sentence.
    func words(for english: String) -> [[String]] {
        let q = Self.bag(english)
        return Array(file.glossary.filter { g in String(g[1].prefix { $0 != "(" }).split(separator: ",").contains { let b = Self.bag(String($0)); return !b.isEmpty && b.isSubset(of: q) } }.prefix(8))
    }
    func isLost(_ line: String) -> Bool { lost.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil }
    private func told(_ talk: [TalkTurn]) -> [String] { isLost(talk.last?.text ?? "") ? [] : talk.compactMap(\.english).filter { !$0.isEmpty }.suffix(8) }

    /// Who this person is to the learner: age, role, for the brief, for the wording.
    func bond(_ who: String, _ m: Head) -> [String] { file.bonds[m.bond ?? (who == "buwa" ? "partner's father" : "partner's mother")] ?? file.bonds[""]! }
    func filled(_ who: String, _ t: String, _ m: Head) -> String {
        let b = bond(who, m); var t = t.replacing("{age}", with: b[0]).replacing("{role}", with: b[1]).replacing("{bond}", with: b[2])
        for (k, v) in file.calls { t = t.replacing("{\(k)}", with: m.calls[k] ?? v) }
        return t
    }
    /// Who they are, and what's in their head.
    private func brief(_ who: String, _ m: Head) -> String {
        let p = file.people[who]!
        let part = { (h: String, l: [String]) in l.isEmpty ? "" : "\n\n\(h)\n" + l.map { "- " + $0 }.joined(separator: "\n") }
        return "\(filled(who, p.who, m)) You are \(p.how). \(p.always.joined(separator: " "))\n\(filled(who, p.others, m))\n\(file.rules)" + (m.when.isEmpty ? "" : "\n\nIt's \(m.when).") + part("Your day today. Tell it only if it fits, and one thing at a time:", m.day) + part("On your mind these days:", m.wants)
            + part("From your earlier talks with them, all still true. Don't tell it again as if it were new, ask how it went:", m.kept) + part("What you heard at home:", m.heard) + (m.aim.isEmpty ? "" : "\n\nA hint, only if it fits what they just said: \(m.aim)")
    }
    /// First step: what did they mean, and what would this person answer? In English, because the model thinks better there, and it keeps the talk apart from the wording.
    public func planning(_ who: String, _ talk: [TalkTurn], level: String = "", head: Head = Head()) -> Request {
        let p = file.people[who]!, line = talk.last?.text ?? ""; var s = brief(who, head)
        if let last = talk.last(where: { !($0.english ?? "").isEmpty })?.english, isLost(line) { s += file.again.replacing("{0}", with: last) }
        let hard = words(in: line) + words(for: line), old = told(talk)
        if !hard.isEmpty { s += "\n\nWords in what they just said: " + hard.map { "\($0[0]) = \($0[1])" }.joined(separator: "; ") }
        if !old.isEmpty { s += "\n\nYou already said this, so say something new, start another way, and never offer the same thing twice: " + old.joined(separator: " / ") }
        s += file.levels[level]! + file.plan.replacing("{0}", with: bond(who, head)[1]) + (line == file.enter ? file.first : "")
        let show = p.show.flatMap { [Part($0[0]), Part($0[1], fromModel: true)] }
        let before = talk.suffix(24).map { t in t.isLearner ? Part(t.text) : Part("They mean: \(t.means ?? "")\nI answer: \(t.english ?? "")", fromModel: true) }
        return Request(system: s, messages: show + before, warmth: 0.4, most: 80)
    }
    /// What came back: what they meant, and the answer. Nil when the model didn't keep to the form.
    public static func plan(from text: String) -> (means: String, english: String)? {
        guard let r = text.range(of: "I answer:") else { return nil }
        let e = text[r.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n").first.map(String.init) ?? ""
        return e.isEmpty ? nil : (text[..<r.lowerBound].replacing("They mean:", with: "").trimmingCharacters(in: .whitespacesAndNewlines), e)
    }
    /// Whether this person has said about the same already.
    public func isAgain(_ english: String, _ talk: [TalkTurn]) -> Bool {
        let q = Self.bag(english).subtracting(dull)
        return told(talk).contains { Double(q.intersection(Self.bag($0).subtracting(dull)).count) >= 0.5 * Double(max(1, q.count)) }
    }
    /// The words of an English line that carry its meaning.
    func meaning(_ s: String) -> Set<String> { Self.bag(s).subtracting(dull) }
    func isSame(_ a: String, _ b: String) -> Bool { let x = meaning(a); return !x.isEmpty && Double(x.intersection(meaning(b)).count) >= 0.6 * Double(x.count) }
    /// Second step: how that's said at home, with the nearest things family says in front of it.
    public func saying(_ who: String, _ talk: [TalkTurn], _ english: String, level: String = "", head: Head = Head()) -> Request {
        let p = file.people[who]!, b = bond(who, head); var use = words(for: english); for w in words(for: talk.last?.text ?? "") where !use.contains(w) { use.append(w) }
        var s = file.say.replacing("{who}", with: b[1]).replacing("{to}", with: b[3]).replacing("{says}", with: file.says[p.says]!) + (level.isEmpty ? "" : file.easy) + "\n\nThe talk just now: " + talk.suffix(3).map(\.text).filter { !$0.hasPrefix("(") }.joined(separator: " / ")
        if !use.isEmpty { s += "\n\nWords: " + use.map { "\($0[1]) = \($0[0])" }.joined(separator: "; ") }
        return Request(system: s, messages: near(english).reversed().flatMap { [Part($0[0]), Part($0[1], fromModel: true)] } + [Part(english)], warmth: 0.2, most: 70)
    }
    /// Third step: which of these would really be said? The model answers with a letter.
    public func picking(_ who: String, _ english: String, _ ways: [String], head: Head = Head()) -> Request {
        let b = bond(who, head)
        return Request(system: file.pick.replacing("{who}", with: b[1]).replacing("{to}", with: b[3]), messages: [Part(english + "\n" + ways.enumerated().map { "\(Character(Unicode.Scalar(65 + UInt8($0)))). \($1)" }.joined(separator: "\n"))], warmth: 0, most: 3)
    }

    // MARK: - What's wrong with a reply

    /// Nothing found isn't the same as good Nepali.
    public func faults(_ reply: String, after talk: [TalkTurn], says: String = "2m") -> [Fault] {
        let ws = Self.nepali(reply), ps = ws.map(Self.plain), mine = talk.filter { !$0.isLearner }.map(\.text); var out: [Fault] = []
        let add = { (w: Int, t: String) in out.append(Fault(weight: w, what: t)) }
        if ps.isEmpty { return [Fault(weight: 9, what: "empty")] }
        if reply.unicodeScalars.contains(where: { c in let v = c.value; return (65...90).contains(v) || (97...122).contains(v) || (0x980...0xFFF).contains(v) || (0x600...0x6FF).contains(v) || (0x4E00...0x9FFF).contains(v) || "*#[]".unicodeScalars.contains(c) }) { add(5, "not Nepali letters") }
        for (w, p) in zip(ws, ps) where hindi.contains(p) { add(4, "Hindi: " + w) }
        for (w, p) in zip(ws, ps) where file.book.contains(where: { p.hasPrefix(scalars: $0) }) { add(2, "bookish: " + w) }
        for w in ws where !isKnown(w) { if isEnglish(w) { add(1, "English: " + w) } else { add(3, "no such word: " + w) } }
        if ps.count > 18 { add(2, "long") }
        for (a, b) in zip(ps, ps.dropFirst()) where a == b && a.unicodeScalars.count < 3 { add(3, "said twice: " + a) }
        let line = ps.joined(separator: " "), isOther = third.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil
        if says == "2m" {
            if line.contains(Self.plain("तपाईं")) || ps.contains(Self.plain("हजुर")) { add(4, "says तपाईं") }
            for (w, p) in zip(ws, ps) {
                let t = tags(p); if t.isEmpty { continue }
                if t.isSubset(of: [.tapai, .order]) || (t.isSubset(of: [.tapai, .they]) && !isOther) { add(4, "respect that doesn't fit: " + w) }
                if t.isSubset(of: [.low, .order]) { add(3, "too low: " + w) }
            }
        } else {
            if ps.contains(where: { p in ["तिमी", "तिम्र", "तँ", "तेरो"].contains { p.hasPrefix(scalars: Self.plain($0)) } }) { add(4, "says तिमी") }
            for (w, p) in zip(ws, ps) { let t = tags(p); if !t.isEmpty, t.isSubset(of: [.timi, .order]) { add(3, "too familiar: " + w) } }
        }
        for s in reply.split(whereSeparator: { "।?!".contains($0) }) {
            let q = Self.nepali(String(s)).map(Self.plain); guard q.count > 1 else { continue }
            let verb = { (not: [String]) in q.reversed().first { !self.tags($0).isEmpty && !not.contains($0) } }
            if ["म", "मैले"].contains(q[0]), !s.contains(","), let v = verb(["न", "नि"]), tags(v).isDisjoint(with: [.i, .we, .nobody, .order]) { add(3, "म with " + v) }
            let whole = q.joined(separator: " ")
            if later.firstMatch(in: whole, range: NSRange(whole.startIndex..., in: whole)) != nil, let v = Self.nepali(String(s)).reversed().first(where: { !["न", "नि", "है"].contains($0) && !self.tags(Self.plain($0)).isEmpty }) {
                let t = tags(Self.plain(v)); if t.contains(.timi), t.contains(.order) || v.hasSuffix(scalars: "ऊ") || v.hasSuffix(scalars: "उ") { add(1, "an order for later: " + v) }
            }
            if [Self.plain("तिमी"), Self.plain("तिमीले")].contains(q[0]), let v = verb(["न", "नि", "त"]), tags(v).isDisjoint(with: [.timi, .nobody, .order]), v != Self.plain("होला") { add(3, "तिमी with " + v) }
        }
        let me = Set(ps).subtracting(small)
        for old in mine.suffix(6) {
            let both = me.intersection(Set(Self.nepali(old).map(Self.plain)).subtracting(small)).count
            if !me.isEmpty, Double(both) / Double(me.count) > 0.6, both > 1 { add(4, "said before: " + old); break }
        }
        let runs = { (q: [String]) -> Set<String> in q.count < 3 ? [] : Set((0...(q.count - 3)).map { q[$0..<$0 + 3].joined(separator: " ") }) }
        let seen = runs(ps).intersection(mine.suffix(8).reduce(into: Set<String>()) { $0.formUnion(runs(Self.nepali($1).map(Self.plain))) })
        if let s = seen.min(by: { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }) { add(3, "words said before: " + s) }
        if mine.contains(reply.trimmingCharacters(in: .whitespacesAndNewlines)) { add(6, "the same again") }
        let asks = { (s: String) in s.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?") }
        if asks(reply), mine.count > 1, mine.suffix(2).allSatisfy(asks) { add(2, "third question in a row") }
        return out
    }
}

extension String {
    // Swift counts a vowel sign with its letter, and a word may end inside one: these compare the signs themselves.
    func hasPrefix(scalars p: String) -> Bool { unicodeScalars.starts(with: p.unicodeScalars) }
    func hasSuffix(scalars p: String) -> Bool { let n = p.unicodeScalars.count; return unicodeScalars.count >= n && unicodeScalars.suffix(n).elementsEqual(p.unicodeScalars) }
    func dropping(scalars n: Int) -> String { var s = String.UnicodeScalarView(); s.append(contentsOf: unicodeScalars.dropLast(n)); return String(s) }
}
