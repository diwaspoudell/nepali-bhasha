import Foundation

/// A free talk with someone in the family. A model on the phone makes up what they say; this file holds everything around it, so that it can be tested without the model:
/// what the model is given, which reply is thrown out and what goes on the record. tools/talk does the same in Python, and the tests compare the two.
public struct TalkTurn: Codable, Sendable, Equatable {
    public var isLearner: Bool
    /// What was heard or said, in Nepali (a learner may mix in English).
    public var text: String
    /// What the model took a learner's line to mean, and what it decided to answer. Both in English, on the reply.
    public var means: String?, english: String?
    /// What went to the model with a learner's line, for that turn only. It stays with the line, so that the talk reads the same again.
    public var note: String?
    public init(learner text: String) { isLearner = true; self.text = text }
    public init(reply text: String, means: String, english: String) { isLearner = false; self.text = text; self.means = means; self.english = english }
}

/// One message to the model. `fromModel` is its own part of the examples and the talk so far.
public struct Part: Codable, Sendable, Equatable { public var fromModel: Bool, text: String; public init(_ text: String, fromModel: Bool = false) { self.text = text; self.fromModel = fromModel } }

/// What goes to the model for one answer.
public struct Request: Sendable, Equatable { public var system: String, messages: [Part], warmth: Double, most: Int }

public struct Fault: Codable, Sendable, Equatable { public var weight: Int, what: String }

public final class TalkRules: @unchecked Sendable { // nothing here changes once it's read
    public struct Person: Decodable, Sendable { public var says, who, how, others: String; public var always, wants: [String] }
    /// How people are named at home: tools/talk/called.py says what each part is for.
    struct Called: Decodable { var nobody, spouse, wife, own, uncle: String, respect, after, they: [String: String], who, small, not, ends, `is`, alone: [String], elder, he: String }
    /// Whether the Nepali says what the English does: what an English line needs, and what only some English lines may have. tools/talk/means.py
    struct SaysIt: Decodable { var needs, only: [[String]] }
    struct No: Decodable { var en: String, ends, but: [String] }
    struct File: Decodable { var version: String, people: [String: Person], places: [Place], says, length, few, names, calls: [String: String], bonds: [String: [String]], rules, one, enter, day, remember, pass, lost, howto, howtoNe, means: String, loose, named, fix, here: [[String]], flat, unclear, question, asked, asks: String, mine: [[String]], called: Called, misses, missHints: [String: String], saysIt: SaysIt, noPeople: [String], told, me, past, hush, back, odd, yes, feel, slip, goes, doer, guess, elder, busy, fine, should: String, toYou: [String], no: No, spoken: [String], plain: [String], areas: [String], aims: [String: String], levels: [String: String], dull: [String], glossary, acts: [[String]], hindi, book, stems, helps, tails, ends: [String], third, later: String, small, happens, besides: [String], sounds: Sounding }
    /// What the reading aloud goes by: tools/talk/sounds.py says what each list is for.
    struct Sounding: Decodable { var keep, not, both, after, maybe, give, endings: [String] }
    /// Whom a verb form speaks of.
    struct Tags: OptionSet { let rawValue: Int; static let i = Tags(rawValue: 1), we = Tags(rawValue: 2), low = Tags(rawValue: 4), timi = Tags(rawValue: 8), tapai = Tags(rawValue: 16), plainly = Tags(rawValue: 32), they = Tags(rawValue: 128), order = Tags(rawValue: 256), nobody = Tags(rawValue: 512) }

    public static let shared: TalkRules = {
        let text = { (n: String) in try String(contentsOf: Bundle.module.url(forResource: n, withExtension: "txt")!, encoding: .utf8) }
        do { return try TalkRules(Data(contentsOf: Bundle.module(named: "talk")), words: text("words"), english: text("english")) } catch { fatalError("talk.json can't be read: \(error)") }
    }()
    let file: File, forms: [String: Tags], words: Set<String>, english: Set<String>
    let slip: NSRegularExpression, no: NSRegularExpression, loose: [(NSRegularExpression, String)]
    private let spokenOut: [NSRegularExpression], should: NSRegularExpression, happens: Set<String>, toYou: Set<String>, stems: Set<String>, hindi: Set<String>, small: Set<String>, dull: Set<String>, common: Set<String>, acts: [(NSRegularExpression, String)], odd: NSRegularExpression, howto: NSRegularExpression, howtoNe: NSRegularExpression, means: NSRegularExpression, misses: [String: NSRegularExpression], needs: [(NSRegularExpression, NSRegularExpression, String)], only: [(NSRegularExpression, NSRegularExpression, String)], lost: NSRegularExpression, past: NSRegularExpression, hushed: NSRegularExpression, third: NSRegularExpression, later: NSRegularExpression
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
        should = try NSRegularExpression(pattern: file.should); slip = try NSRegularExpression(pattern: file.slip); no = try NSRegularExpression(pattern: file.no.en, options: [.caseInsensitive]); loose = try file.loose.map { (try NSRegularExpression(pattern: $0[0]), $0[1]) }; spokenOut = try file.spoken.map { try NSRegularExpression(pattern: $0, options: [.caseInsensitive]) }
        stems = Set(file.stems); hindi = Set(file.hindi); small = Set(file.small); dull = Set(file.dull); happens = Set(file.happens); toYou = Set(file.toYou); common = Set(file.plain); odd = try NSRegularExpression(pattern: file.odd, options: [.caseInsensitive])
        needs = try file.saysIt.needs.map { (try NSRegularExpression(pattern: $0[0]), try NSRegularExpression(pattern: $0[1]), $0[2]) }; only = try file.saysIt.only.map { (try NSRegularExpression(pattern: $0[0]), try NSRegularExpression(pattern: $0[1]), $0[2]) }
        acts = try file.acts.map { (try NSRegularExpression(pattern: $0[0]), $0[1]) }; howto = try NSRegularExpression(pattern: file.howto, options: [.caseInsensitive]); howtoNe = try NSRegularExpression(pattern: file.howtoNe); means = try NSRegularExpression(pattern: file.means, options: [.caseInsensitive]); misses = try file.misses.reduce(into: [:]) { $0[$1.key] = try NSRegularExpression(pattern: $1.value, options: ["person", "story"].contains($1.key) ? [] : [.caseInsensitive]) }; lost = try NSRegularExpression(pattern: file.lost, options: [.caseInsensitive]); past = try NSRegularExpression(pattern: file.past, options: [.caseInsensitive]); hushed = try NSRegularExpression(pattern: file.hush, options: [.caseInsensitive]); third = try NSRegularExpression(pattern: file.third); later = try NSRegularExpression(pattern: file.later)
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
    static func bag(_ s: String) -> Set<String> { Set(stems(s)) }
    /// The words of an English line in their order, without their endings.
    static func stems(_ s: String) -> [String] {
        var out: [String] = [], now = ""
        for c in s.lowercased().unicodeScalars { if (c.value >= 97 && c.value <= 122) || c == "'" { now.unicodeScalars.append(c) } else if !now.isEmpty { out.append(stem(now)); now = "" } }
        if !now.isEmpty { out.append(stem(now)) }
        return out
    }

    /// Whom a verb form speaks of, also for a verb with a helper. Empty when it's no verb form we know.
    func tags(_ plainWord: String) -> Tags {
        if plainWord.isEmpty { return [] }
        if let t = forms[plainWord] ?? forms[plainWord + "\u{94D}"] { return t } // also गरिस for गरिस्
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
        if w.unicodeScalars.last == "ै" { let b = w.dropping(scalars: 1); if ["", "ा", "ो", "े", "ि", "ु"].contains(where: { words.contains(b + $0) || !tags(b + $0).isEmpty }) { return true } } // निद्रै, खबरै, रित्तै: said with weight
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
    /// Whether the learner speaks of something from before.
    func isHush(_ line: String) -> Bool { hushed.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil }
    /// What a line does, read off its verb: बन्द गरिदिनुस् न asks them to do it, बनाइदिऊँ? asks if one should. Nil for all others.
    func act(_ line: String) -> String? { isLost(line) ? nil : acts.first { $0.0.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil }?.1 }
    /// What they want to be able to say: "expensive" in How do I say "expensive"?
    func howTo(_ line: String) -> String? { (howto.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) ?? howtoNe.firstMatch(in: line, range: NSRange(line.startIndex..., in: line))).flatMap { Range($0.range(at: 1), in: line) }.map { String(line[$0]) } }
    /// A word or line whose meaning is asked for.
    func asksMeaning(_ line: String) -> String? { means.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)).flatMap { m in [1, 2].lazy.compactMap { Range(m.range(at: $0), in: line) }.first }.map { String(line[$0]) } }
    func looksBack(_ line: String) -> Bool { past.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil }
    /// Whom a question is about, read off its last verb: लगाउँछ? is he, लगाउनुहुन्छ? is you.
    func isAboutSomeoneElse(_ line: String) -> Bool {
        guard line.range(of: file.question, options: .regularExpression) != nil, !isLost(line) else { return false }
        guard let v = Self.nepali(line).map(Self.plain).reversed().first(where: { !["न", "नि", "त"].contains($0) && !self.tags($0).isEmpty }) else { return false }
        return tags(v).isSubset(of: Tags(rawValue: 96)) && !happens.contains(v) && !["हो", "होइन", "होला", "हुन्छ"].map(Self.plain).contains(v)
    }
    /// A question, also without its mark, as the listening writes it down. "थाहा छैन कहाँ गयो" asks nothing.
    func isAsked(_ line: String) -> Bool { line.range(of: file.asked, options: .regularExpression) != nil }
    /// Said again in the same words doesn't help here. After हजुर? it does.
    func isUnclear(_ line: String) -> Bool { line.range(of: file.unclear, options: [.regularExpression, .caseInsensitive]) != nil }
    func isLost(_ line: String) -> Bool { lost.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) != nil }
    /// Who this person is to the learner: age, role, for the brief, for the wording.
    func bond(_ who: String, _ m: Head) -> [String] { file.bonds[m.bond ?? who] ?? file.bonds[""]! }
    func filled(_ who: String, _ t: String, _ m: Head) -> String {
        let b = bond(who, m); var t = t.replacing("{age}", with: b[0]).replacing("{role}", with: b[1]).replacing("{bond}", with: b[2])
        for (k, v) in file.calls { t = t.replacing("{\(k)}", with: m.calls[k] ?? v) }
        return t
    }
    /// Who they are, and what's in their head.
    private func brief(_ who: String, _ m: Head) -> String {
        let p = file.people[who]!
        let part = { (h: String, l: [String]) in l.isEmpty ? "" : "\n\n\(h)\n" + l.map { "- " + $0 }.joined(separator: "\n") }
        return "\(filled(who, p.who, m)) You are \(p.how). \(p.always.joined(separator: " "))\n\(filled(who, p.others, m))\n\(file.rules)" + (m.when.isEmpty ? "" : "\n\nIt's \(m.when).") + part("Your day today, in your words. Tell it only if it fits, and one thing at a time:", m.day) + part("On your mind these days:", m.wants)
            + part("From your earlier talks with them, all still true. Don't tell it again as if it were new, ask how it went:", m.kept) + part("What you heard at home:", m.heard) + (m.aim.isEmpty ? "" : "\n\nA hint, only if it fits what they just said: \(m.aim)")
    }
    /// Everything the model reads before the learner's next line: the person, how to answer and the talk so far. It stays the same for the whole talk, so it's read once. No examples and no phrases: it thinks in English, and `Mind.nepali` says it the way people talk at home.
    public func loaded(_ who: String, _ talk: [TalkTurn], level: String = "", head: Head = Head()) -> Request {
        let p = file.people[who]!, b = bond(who, head); var m = head; m.aim = ""
        let rule = file.one.replacing("{role}", with: b[1]).replacing("{to}", with: b[3]).replacing("{says}", with: file.says[p.says]!).replacing("{length}", with: file.length[level] ?? file.length[""]!).replacing("{words}", with: file.few[level] ?? file.few[""]!)
        let said = talk.map { t in t.isLearner ? Part(t.text + (t.note ?? "")) : Part("1. \((t.means ?? "").isEmpty ? "nothing yet" : t.means!)\n2. \(t.english ?? "")\n3. \(t.text)", fromModel: true) }
        return Request(system: brief(who, m) + file.levels[level]! + rule, messages: (talk.first?.isLearner == false ? [Part(file.enter)] : []) + said, warmth: 0.4, most: 90)
    }
    /// Who and when, read off the ending of every verb that they say of themselves: "ल्याएँ, फ्रिजमा राखेको छु" isn't "you brought it".
    func mine(_ line: String) -> [String] {
        let w = Self.nepali(line); var out: [String] = []
        let ends = { (x: String, p: String) in (try? NSRegularExpression(pattern: p))?.firstMatch(in: x, range: NSRange(location: 0, length: x.utf16.count)) != nil }
        for (i, x) in w.enumerated() where tags(Self.plain(x)).contains(.i) {
            if x == "छु", i > 0, ends(w[i - 1], "(?:एको|ेको|एकी|ेकी)$") { out.append("\(w[i - 1]) \(x) = I have done") }
            else if x != "छु", x != "हुँ", let e = file.mine.first(where: { ends(x, $0[0]) }) { out.append("\(x) = \(e[1])") }
        }
        return out
    }
    /// A word or three after a question: खाए, मोमो खाएको. Without the question beside it the model on the phone took it for somebody else's doing and went on with something of its own. Nil when it's no answer; otherwise whether the question was about the learner.
    private func answersIt(_ talk: [TalkTurn]) -> Bool? {
        let line = talk.last?.text ?? "", last = talk.dropLast().last { !$0.isLearner }?.text ?? ""
        guard last.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?"), line != file.enter, !isLost(line), !isAsked(line), line.split(whereSeparator: { $0.isWhitespace || "।?!,.".contains($0) }).count < 4 else { return nil }
        return Self.nepali(last).suffix(2).contains { tags(Self.plain($0)).contains(.timi) }
    }
    /// What only this turn needs. It goes with the learner's line, after everything that stays.
    func note(_ talk: [TalkTurn], aim: String = "", recall: [String] = [], topic: String? = nil) -> String {
        let line = talk.last?.text ?? ""; var out: [String] = []; let hard = words(in: line) + words(for: line)
        if let last = talk.last(where: { !($0.english ?? "").isEmpty })?.english, isLost(line) { out.append(isUnclear(line) ? "They don't understand your last line, \"\(last)\". Say what you meant with other, easier words, nothing new, and not that line again." : "They didn't understand your last line, \"\(last)\". Say it again, shorter and easier, nothing new.") }
        if line == file.enter, let topic { out.append("They said nothing yet, so your first line is only: nothing yet. Your second line opens the talk and comes out of this: \(topic). Say one plain thing, at most eight words. What you wonder about, you ask. Of yourself you say I. They weren't there, so say what it's about. Not \"come in\", not \"sit\".") }
        else if line == file.enter { out.append("They said nothing yet, so your first line is only: nothing yet. Your second line opens the talk: tell one thing of your day, or ask about what they told you last time. At most seven words, and they weren't there, so say what it's about. Not \"come in\", not \"sit\".") }
        if let a = act(line) { out.append(a) }
        let m = mine(line); if !m.isEmpty, !isLost(line) { out.append("By the endings they are the one who does it: " + m.joined(separator: ", ") + ".") }
        if line != file.enter, !isLost(line), isAsked(line) { out.append(file.asks) }
        if let a = answersIt(talk), let last = talk.last(where: { !($0.english ?? "").isEmpty })?.english { out.append("You had asked: \"\(last)\" This is their answer" + (a ? ", and it's about themselves." : ".")) }
        if isAboutSomeoneElse(line) { out.append("Their question isn't about you: it asks about somebody or something else that was just spoken of.") }
        if !hard.isEmpty { out.append(hard.map { "\($0[0]) = \($0[1])" }.joined(separator: "; ")) }
        if !recall.isEmpty { out.append("What you remember, use only what this line is about: " + recall.joined(separator: " / ")) }
        if !aim.isEmpty { out.append("Hint: " + aim) }
        return out.isEmpty ? "" : "\n(\(out.joined(separator: " ")))"
    }
    /// What the model has written, also while it's still writing: 1. what the learner meant, 2. and 3. what's said back, in English and in Nepali, whichever comes first. `own` is its Nepali, and nothing counts before all of it is there.
    /// Without numbers, or when it's over without Nepali, the English sentences that are finished count: then the small model says them.
    func read(_ text: String, isOver: Bool = false) -> (said: [String], isWhole: Bool, means: String, own: String) {
        let l = text.split(separator: "\n", omittingEmptySubsequences: true).map(Self.line).filter { !$0.isEmpty }, isNepali = { (s: String) in s.unicodeScalars.contains { (0x900...0x97F).contains($0.value) } }
        guard l.count > 1 else { return ([], false, l.first ?? "", "") }; let isEnded = isOver || text.hasSuffix("\n"), two = l[1...].prefix(2)
        if let ne = two.first(where: isNepali), let en = two.first(where: { !isNepali($0) }) { let isWhole = l.count > 3 || isEnded, e = spoken(en); return (isWhole && !e.isEmpty ? [e] : [], isWhole, named(meant(l[0])), Self.ended(ne)) }
        if isNepali(l[1]) || !isOver && text.drop(while: \.isWhitespace).hasPrefix("1") { return ([], false, named(meant(l[0])), "") }
        let isWhole = l.count > 2 || isEnded, all = Self.sentences(spoken(l[1])); return (isWhole ? all : Array(all.dropLast()), isWhole, named(meant(l[0])), "")
    }
    /// "You said "It's cold"" is "It's cold". Written once, it would go on like that through the whole talk.
    private func meant(_ s: String) -> String {
        let t = s.replacingOccurrences(of: file.told, with: "", options: [.regularExpression, .caseInsensitive]).replacing(#/ *\([^)]*\)|["\u{201C}\u{201D}]/#, with: "").trimmingCharacters(in: .whitespaces); return t.isEmpty ? s : t.prefix(1).uppercased() + t.dropFirst()
    }
    /// Its Nepali without stars and remarks in brackets, and with a mark at the end.
    private static func ended(_ s: String) -> String {
        let t = s.replacing(#/\([^)]*\)|[*_#]/#, with: "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard let last = t.unicodeScalars.last, !"।?!".unicodeScalars.contains(last) else { return t }; return (last == "." ? String(t.dropLast()) : t) + "।"
    }
    /// One of its lines without the number in front and the marks around it.
    private static func line(_ s: Substring) -> String {
        let t = s.drop { $0.isWhitespace }, body = t.first.map { "123".contains($0) } == true && t.dropFirst().first.map { ".)".contains($0) } == true ? t.dropFirst(2) : t
        return body.trimmingCharacters(in: CharacterSet(charactersIn: " \t\r\"\u{201C}\u{201D}"))
    }
    /// "You forgot your umbrella?" after "I forgot my umbrella": they know what they said. "A bike?" is fine. The first sentence counts, when most of its words are theirs and it adds one at most.
    private func has(_ k: String, _ s: String) -> Bool { misses[k]!.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil }
    /// "I'll clean it right away" came out as म सिकाउँछु, I'll teach. What the Nepali says that the English doesn't, or the other way round. The same as other() in tools/talk/means.py.
    func saysElse(_ nepali: String, _ english: String) -> String? {
        if nepali.isEmpty || english.isEmpty { return nil }
        let e = english.replacingOccurrences(of: "’", with: "'").lowercased(), finds = { (r: NSRegularExpression, s: String) in r.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil }
        if let n = needs.first(where: { finds($0.0, e) && !finds($0.1, nepali) }) { return "no " + n.2 }
        return only.first { finds($0.0, nepali) && !finds($0.1, e) }?.2
    }
    /// What's missing in an answer, or nothing: a yes or no, a name, or it gives the order back. The same as miss() in tools/talk/answers.py, where it stands how often it's right.
    func miss(_ means: String, _ english: String) -> String? {
        let all = english.trimmingCharacters(in: .whitespacesAndNewlines), said = Self.sentences(all), first = said.first ?? "", asks = means.contains("?")
        if has("empty", all) || has("stock", all) && !asks && means.split(whereSeparator: \.isWhitespace).count > 2 { return "what else" }
        if has("habit", means), has("yet", all) { return "not yet" }
        if has("order", means), has("back", all), !all.prefix(while: { $0 != "." }).hasSuffix("?") { return "an order back" }
        if has("asks", means), !has("says", first) { return "yes or no" }
        if asks, said.count == 1, all.hasSuffix("?"), !has("wants", means) { return "a question back" }
        if has("who", means) {
            let people = misses["person"]!.matches(in: all, range: NSRange(all.startIndex..., in: all)).compactMap { Range($0.range, in: all).map { String(all[$0]) } }
            if people.allSatisfy(file.noPeople.contains) { return "who" }
        }
        return !asks && !has("told", means) && has("story", all) ? "another story" : nil
    }
    /// Whether that can only be told when all of the answer is there: it asks for a person, or the answer begins with a question.
    func needsAll(_ means: String, _ first: String) -> Bool { has("who", means) || means.contains("?") && first.hasSuffix("?") }
    func isEcho(_ english: String, of means: String) -> Bool { let a = meaning(Self.sentences(english).first ?? ""), b = meaning(means); return a.count > 1 && Double(a.intersection(b).count) >= 0.6 * Double(a.count) && a.subtracting(b).count < 2 }
    /// What only a written English answer has goes: sighs, pet names, stars, a remark in brackets.
    func spoken(_ en: String) -> String {
        var t = en.replacing("\u{2019}", with: "'").replacing("\u{2018}", with: "'").replacing("\u{201C}", with: "").replacing("\u{201D}", with: "").replacing("\"", with: "").replacing("\u{2026}", with: ".")
        for x in spokenOut { t = x.stringByReplacingMatches(in: t, range: NSRange(t.startIndex..., in: t), withTemplate: "") }
        t = t.split(whereSeparator: \.isWhitespace).joined(separator: " ").trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
        for m in should.matches(in: t, range: NSRange(t.startIndex..., in: t)).reversed() { // "you should wear a shawl" is a lecture in Nepali too, "wear a shawl" isn't
            guard let whole = Range(m.range, in: t), let verb = Range(m.range(at: 2), in: t) else { continue }; let start = Range(m.range(at: 1), in: t).map { String(t[$0]) } ?? ""; t.replaceSubrange(whole, with: start + (start.hasPrefix(",") ? String(t[verb].prefix(1)) : t[verb].prefix(1).uppercased()) + t[verb].dropFirst())
        }
        t = t.prefix(1).uppercased() + t.dropFirst() // "Oh, that is not good": the sigh is gone
        for (x, to) in loose { t = x.stringByReplacingMatches(in: t, range: NSRange(t.startIndex..., in: t), withTemplate: to) } // "That is good news. Tell me more about it." is English: कति राम्रो! भन न।
        for m in Self.begins.matches(in: t, range: NSRange(t.startIndex..., in: t)).reversed() { if let r = Range(m.range(at: 1), in: t) { t.replaceSubrange(r, with: t[r].uppercased()) } }
        return t
    }
    private static let begins = try! NSRegularExpression(pattern: "(?:^|[.?!] )([a-z])")
    private func swap(_ t: String, _ p: String, _ by: String) -> String { try! NSRegularExpression(pattern: p).stringByReplacingMatches(in: t, range: NSRange(t.startIndex..., in: t), withTemplate: by) }
    /// Mrs. Sharma is Sharma aunty, and my nephew Rohan is Rohan.
    func named(_ en: String) -> String { file.named.reduce(en) { swap($0, $1[0], $1[1]) } }
    /// Nobody says श्रीमती शर्मा or calls a nephew nephew. The owner heard both in build 27.
    func calledWrong(_ reply: String, _ english: String) -> String? {
        let ws = Self.nepali(reply), find = { (p: String) in ws.first { Self.plain($0).range(of: "^(?:\(p))", options: .regularExpression) != nil } }
        if let w = find(file.called.nobody) { return w }
        if !english.isEmpty, let w = find(file.called.spouse), english.range(of: file.called.wife, options: [.regularExpression, .caseInsensitive]) == nil { return w }
        return english.range(of: file.called.own, options: [.regularExpression, .caseInsensitive]).map { english[$0].lowercased() }
    }
    /// मिना आन्टी आउनुभएको थियो, never आएकी थिइन्: an uncle and an aunty are spoken of with respect. Only the last verb, and only when nobody else can be meant by it.
    func withRespect(_ sentence: String, asked: Bool = false) -> String {
        let c = file.called; var w = sentence.components(separatedBy: " "); if asked { w = w.map { c.they[Self.plain($0)] ?? $0 } } // asked how Mina aunty is: उहाँ, never उनी
        let sentence = w.joined(separator: " "), p = w.map { Self.plain($0.filter { !"।?!,".contains($0) }) }, he = ["उहाँ", "उहाँले"].map(Self.plain); var who = p.indices.filter { c.who.contains(p[$0]) || asked && he.contains(p[$0]) }
        if asked, who.isEmpty, p.allSatisfy({ c.alone.contains($0) || c.small.contains($0) || c.respect[$0] != nil || c.after[$0] != nil }) { who = [-1] } // आएको छैन।
        guard who.count == 1, let at = who.first, !sentence.contains(","), !p.contains(where: { $0.contains(Self.plain("नुभ")) || $0.contains(Self.plain("नुह")) }), !p.contains(where: { x in c.not.contains(x) || c.ends.contains(x) || x.unicodeScalars.count > 3 && c.ends.contains { x.hasSuffix(scalars: $0) } }) else { return sentence }
        let done = Self.plain("भएको"), had = { (i: Int) in i < 0 ? false : c.respect[p[i]].map { Self.plain($0).hasSuffix(scalars: done) } ?? false }
        var i = p.count - 1; while i > at, c.small.contains(p[i]), !(p[i] == Self.plain("होला") && had(i - 1)) { i -= 1 }
        guard i > at, !(c.is.contains(p[i]) && i == at + 1), !(p[i] == Self.plain("भयो") && p.contains(Self.plain("के"))) else { return sentence }
        if i - 1 > at, had(i - 1), let a = c.after[p[i]] { w[i - 1] = c.respect[p[i - 1]]!; w[i] = a }
        else if let r = c.respect[p[i]], !["रहेको", "रहेका", "रहेकी"].map(Self.plain).contains(where: { i > 0 && p[i - 1].hasSuffix(scalars: $0) }) { w[i] = r }
        return w.joined(separator: " ")
    }
    /// A neighbour is अंकल, काका is the father's brother. The learner's own काका stays.
    /// "आमा खाना खानुभयो?" is said to her, so खाएँ is her own (`file.me`).
    func called(_ text: String, after line: String, english: String = "", fix: Bool = false) -> String {
        let c = file.called, isOwn = text.range(of: file.me, options: .regularExpression) != nil, asked = !isOwn && (line.range(of: file.elder, options: .regularExpression) != nil || line.range(of: c.elder, options: .regularExpression) != nil && english.range(of: c.he, options: [.regularExpression, .caseInsensitive]) != nil), t = line.contains("काका") ? text : swap(text, file.called.uncle, "अंकल"); var out = "", s = ""
        let close = { let body = s.trimmingCharacters(in: .whitespaces); out += s.isEmpty || body.isEmpty ? s : s.replacingOccurrences(of: body, with: self.withRespect(body, asked: asked)); s = "" }
        for u in t.unicodeScalars { if "।?!".unicodeScalars.contains(u) { close(); out.unicodeScalars.append(u) } else { s.unicodeScalars.append(u) } }
        close(); return fix ? file.fix.reduce(out) { swap($0, $1[0], $1[1]) } : out // भात राम्रो छ कि? hangs in the air
    }
    /// Of the four things thought up for a day, two with a point: "I saw a red kite" is true, and nobody tells it. The same as day_lines() in tools/talk/agent.py.
    func dayLines(_ text: String) -> [String] {
        let all = text.split(separator: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).hasSuffix(":") }.map { String($0.drop { $0.isWhitespace || $0.isNumber || "-*•.)".contains($0) }).trimmingCharacters(in: .whitespaces) }.filter { (3...18).contains($0.split(separator: " ").count) }.prefix(4).map { named($0.replacing("*", with: "").trimmingCharacters(in: CharacterSet(charactersIn: "\"\u{201C}\u{201D} "))) }
        let isGood = all.map { $0.range(of: file.flat, options: [.regularExpression, .caseInsensitive]) == nil }, good = { (r: Range<Int>) in r.filter { isGood[$0] }.map { all[$0] } }
        guard all.count == 4 else { return Array(good(0..<all.count).prefix(2)) }; let a = good(0..<2), b = good(2..<4); return Array((a.prefix(1) + b.prefix(1) + a.dropFirst() + b.dropFirst()).prefix(2))
    }
    /// गाडी चलाउनुभएको छ? is answered with छैन, not होइन. The word goes when nobody asked हो?; what follows it says it all.
    func straight(_ said: String, after line: String, english: String = "") -> String {
        let felt = said.replacing(try! Regex(file.feel, as: (Substring, Substring, Substring).self)) { $0.output.1 + ($0.output.2 == "म" ? "मलाई" : $0.output.2 + "लाई") } // hunger and cold come to somebody: मलाई भोक लाग्यो
        let sub = { (t: String, p: String, by: String) in try! NSRegularExpression(pattern: p).stringByReplacingMatches(in: t, range: NSRange(t.startIndex..., in: t), withTemplate: by) }
        let reply = sub(sub(sub(line.range(of: file.elder, options: .regularExpression) == nil ? felt : sub(sub(file.here.reduce(felt) { sub($0, $1[0], $1[1]) }, file.busy, "$1रहनुभएको छ"), file.fine, "$1 हुनुहुन्छ"), file.guess, "$1 होला"), file.goes, "$1न"), file.doer, "$1ले") // घुम्न जाऊ, never घुम्नु जाऊ; हरिले जित्यो, never हरि जित्यो
            .replacingOccurrences(of: line.contains("हाकिम") ? "मालिक" : "\u{0}", with: "हाकिम") // their own word for the boss
            .replacingOccurrences(of: "\u{0947}\u{0902}", with: "\u{0947}\u{0901}", options: .literal)     // किनें is written किनेँ, and sounds the same
        guard Set(Self.nepali(line)).isDisjoint(with: ["हो", "होइन", "हैन", "होला"]) else { return called(reply, after: line, english: english, fix: true) }
        return called(reply.replacing(try! Regex(file.yes), maxReplacements: 1) { _ in "" }, after: line, english: english, fix: true)
    }
    /// What a Nepali line means, read by a model that isn't told what it was meant to say.
    func backwards(_ nepali: String) -> Request { Request(system: file.back, messages: [Part(nepali)], warmth: 0, most: 30) }
    /// How much of one English line is in the other, from 0 to 1. What's called odd counts for less.
    func closeness(_ a: String, _ b: String) -> Double {
        let plain = b.split(maxSplits: 1, omittingEmptySubsequences: false) { $0 == "(" || $0.isNewline }.first.map(String.init) ?? "", x = meaning(a), y = meaning(plain)
        return Double(x.intersection(y).count) / Double(max(1, x.union(y).count)) - (odd.firstMatch(in: b, range: NSRange(b.startIndex..., in: b)) == nil ? 0 : 0.5)
    }
    /// What they bring up for the third time in four replies, though the learner doesn't talk about it: the radio, and the radio again.
    func again(_ english: String, after talk: [TalkTurn]) -> String? {
        let replies = talk.filter { !$0.isLearner }, mine = replies.filter { !($0.english ?? "").isEmpty }.suffix(3).map { Self.bag($0.english!) }, theirs = replies.suffix(2).reduce(into: Set<String>()) { $0.formUnion(Self.bag($1.means ?? "")) }
        return meaning(english).subtracting(common).subtracting(theirs).filter { w in mine.count { $0.contains(w) } > 1 }.min()
    }
    /// The words of an English line that carry its meaning.
    /// Two words are said back the same way whatever they mean, and there's little in them to compare.
    static func isLongEnough(_ english: String) -> Bool { english.split(separator: " ").count > 2 }
    func meaning(_ s: String) -> Set<String> { Self.bag(s).subtracting(dull) }
    func isSame(_ a: String, _ b: String) -> Bool { let x = meaning(a); return !x.isEmpty && Double(x.intersection(meaning(b)).count) >= 0.6 * Double(x.count) }
    // MARK: - What's wrong with a reply

    /// तिमी, तिम्रो, तेरो, or तँ itself. In the plain spelling तँ is just त, and that begins तपाईं and तिर्खा too.
    private static let you = ["तिमी", "तिम्र", "तेरो"].map(plain)
    private static func isYou(_ word: String, _ p: String) -> Bool { word.hasPrefix(scalars: "तँ") || you.contains { p.hasPrefix(scalars: $0) } }
    /// Said to an elder it would be too familiar: तिमी, or a verb that goes with it.
    func isTooFamiliar(_ s: String) -> Bool { Self.nepali(s).contains { w in let p = Self.plain(w), t = tags(p); return Self.isYou(w, p) || w.unicodeScalars.count > 1 && ["यौ", "छौ", "ऊ"].contains { w.hasSuffix(scalars: $0) } || !t.isEmpty && t.isSubset(of: [.timi, .order]) } }
    private static let sound: [UnicodeScalar: Character] = {
        var m: [UnicodeScalar: Character] = [:]
        for (s, c) in [("कखkq", "k"), ("गघg", "g"), ("चछ", "c"), ("जझjz", "j"), ("टठतथt", "t"), ("डढदधd", "d"), ("णनञङ\u{902}n", "n"), ("पफpf", "p"), ("बभवbvw", "b"), ("मm", "m"), ("रr", "r"), ("लl", "l"), ("शषसs", "s")] as [(String, Character)] { for u in s.unicodeScalars { m[u] = c } }; return m
    }()
    /// The consonants of a word, the same for टाइगर and Tiger.
    static func bones(_ w: String) -> String {
        var out = ""; for u in w.lowercased().replacing("ph", with: "f").replacing("ch", with: "\u{1}").replacing("c", with: "k").unicodeScalars { if let c = u.value == 1 ? "c" : sound[u], out.last != c { out.append(c) } }; return out
    }
    private static let noName: Set<String> = ["Nepal", "Nepali", "Aama", "Buwa", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday", "English", "Dashain", "Tihar"], capital = try! NSRegularExpression(pattern: "(?<=[a-z,] )[A-Z][a-z]{3,}\\b")
    /// The names in the learner's lines, as the English has them and as they said them. A name is said the way they said it: their dog टाइगर became बाघ, a tiger.
    static func names(_ talk: [TalkTurn]) -> [String: String] {
        var out: [String: String] = [:]
        for (a, b) in zip(talk, talk.dropFirst()) where a.isLearner && !b.isLearner {
            let m = b.means ?? ""; for r in capital.matches(in: m, range: NSRange(m.startIndex..., in: m)) { let n = String(m[Range(r.range, in: m)!]), k = bones(n); if !noName.contains(n), k.count > 1, let w = nepali(a.text).first(where: { bones($0) == k }) { out[n] = w } }
        }
        return out
    }
    /// Somebody's something, and not "it's" or "Tiger's sleeping".
    private static let owner = "\\b(?!(?:[Ii]t|[Tt]hat|[Tt]his|[Ww]hat|[Ww]ho|[Ll]et|[Tt]here|[Hh]ere|[Ww]here|[Hh]ow|[Hh]e|[Ss]he|[Ee]verything|[Nn]obody|[Ee]verybody)')[A-Za-z]+'s (?!(?:not|a|an|the|been|very|so|too|just|still|already|here|there|out|in|on|at|gone|good|fine|okay|coming|[a-z]+ing)\\b)[a-z]", whose = ["को", "का", "की", "कै", "कोमा"].map(plain), ours = ["मेर", "हाम्र", "तिम्र", "आफ्न"].map(plain)
    /// Nothing found isn't the same as good Nepali.
    /// Whether one of the two sentences says no and the other doesn't. With कि it's both at once: छ कि छैन.
    func isOpposite(_ english: String, _ nepali: String) -> Bool {
        let p = Self.nepali(nepali).map(Self.plain), n = Self.plain("न"); guard !p.isEmpty, !p.contains(Self.plain("कि")), english.range(of: "^No\\b", options: .regularExpression) == nil else { return false } // "No, that's too much" needs none
        let saysNo = p[0] == n || p.contains { w in !file.no.but.contains(w) && (file.no.ends.contains { w.hasSuffix(scalars: $0) } || w.unicodeScalars.count > 2 && w.hasPrefix(scalars: n) && !tags(String(String.UnicodeScalarView(w.unicodeScalars.dropFirst()))).isEmpty) }
        return (no.firstMatch(in: english, range: NSRange(english.startIndex..., in: english)) != nil) != saysNo
    }

    public func faults(_ reply: String, after talk: [TalkTurn], says: String = "2m", english: String = "") -> [Fault] {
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
            if zip(ws, ps).contains(where: { Self.isYou($0, $1) }) { add(4, "says तिमी") }
            for (w, p) in zip(ws, ps) { let t = tags(p); if !t.isEmpty, t.isSubset(of: [.timi, .order]) { add(3, "too familiar: " + w) } }
        }
        for s in reply.split(whereSeparator: { "।?!".contains($0) }) {
            let q = Self.nepali(String(s)).map(Self.plain); if q.first == Self.plain("मैले"), q.dropFirst().allSatisfy({ $0 == "त" }) { add(3, "who, and not what") }; guard q.count > 1 else { continue }
            let verb = { (not: [String]) in q.reversed().first { !self.tags($0).isEmpty && !not.contains($0) } }
            if ["म", "मैले"].contains(q[0]), !s.contains(","), !file.besides.contains(where: { Self.plain(String(s)).contains($0) }), let v = verb(["न", "नि"]), tags(v).isDisjoint(with: [.i, .we, .nobody, .order]) { add(3, "म with " + v) }
            let raw = Self.nepali(String(s)); if says == "2m", raw.last == "न", raw[raw.count - 2].hasSuffix(scalars: "नु") { add(1, "not an order: " + raw[raw.count - 2]) } // जाऊ न, जानुस् न or जानु है, never जानु न
            if let i = q.dropFirst().dropLast().firstIndex(of: "जुन"), !["पनि", "दिन", "सुकै"].map(Self.plain).contains(q[i + 1]) { add(3, "put together like English: जुन") }
            if q.count > 2, [Self.plain("हो"), Self.plain("होइन")].contains(q.last!), q.prefix(2).contains(where: Set(["उसले", "उनले", "यसले", "त्यसले", "तिमीले", "उहाँले"].map(Self.plain)).contains), !q.dropLast().contains(where: { tags($0).contains(.nobody) }) { add(3, "ले with हो") }
            if ["बुवा", "बुवाले", "आमा", "आमाले"].map(Self.plain).contains(q[0]), !s.contains(","), !q.contains(where: { $0.hasSuffix(scalars: Self.plain("ेको")) || $0.hasSuffix(scalars: Self.plain("एको")) }), let v = verb(["न", "नि", "त"]), tags(v) == .plainly, !happens.contains(v) { add(2, "no respect for them: " + v) } // बुवा क्रिकेट हेर्यो: about him it's हेर्नुभयो
            if q.contains(where: [Self.plain("तिमी"), Self.plain("तपाईं")].contains), let x = zip(raw, q).first(where: { $1 == Self.plain("राम्री") || $1.unicodeScalars.count > 3 && $1.hasSuffix(scalars: Self.plain("ेकी")) })?.0 { add(3, "takes them for a woman: " + x) }
            if raw.last == "माया", raw.count > 1, s.split(separator: ",").count > 1, s.split(separator: ",").last!.trimmingCharacters(in: .whitespaces) == "माया" { add(3, "a pet name: माया") }
            let whole = q.joined(separator: " ")
            if later.firstMatch(in: whole, range: NSRange(whole.startIndex..., in: whole)) != nil, let v = Self.nepali(String(s)).reversed().first(where: { !["न", "नि", "है"].contains($0) && !self.tags(Self.plain($0)).isEmpty }) {
                let t = tags(Self.plain(v)); if t.contains(.timi), t.contains(.order) || v.hasSuffix(scalars: "ऊ") || v.hasSuffix(scalars: "उ") { add(1, "an order for later: " + v) }
            }
            if [Self.plain("तिमी"), Self.plain("तिमीले")].contains(q[0]), !s.contains(","), let v = verb(["न", "नि", "त"]), tags(v).isDisjoint(with: [.timi, .nobody, .order]), v != Self.plain("होला") { add(3, "तिमी with " + v) }
        }
        // When the English is about the speaker, the Nepali has to be too: सुनिनँ, not सुनेन.
        for (a, b) in zip(Self.sentences(english), reply.split(whereSeparator: { "।?!".contains($0) }).filter({ !$0.allSatisfy(\.isWhitespace) })) where ["I ", "I'll ", "I'm ", "I'd ", "I've "].contains(where: { a.hasPrefix($0) }) {
            guard let v = Self.nepali(String(b)).reversed().first(where: { let p = Self.plain($0); return !["न", "नि", "त"].contains(p) && !self.tags(p).isEmpty }) else { continue }
            let t = tags(Self.plain(v)), l = Self.plain(String(b)); if t.isDisjoint(with: [.i, .we, .order, .nobody]), !happens.contains(Self.plain(v)), !["मलाई", "मेर", "हाम"].contains(where: { l.contains(Self.plain($0)) }) { add(3, "not about me: " + v) }
        }
        if let w = calledWrong(reply, english) { add(3, "not by name: " + w) }
        if let w = saysElse(reply, english) { add(3, "says something else: " + w) } // then the small model says it, when it says the same thing
        if !english.isEmpty { for (n, w) in Self.names(talk) where english.range(of: "\\b\(n)\\b", options: .regularExpression) != nil && !Self.nepali(reply).contains(where: { $0.unicodeScalars.starts(with: w.unicodeScalars) }) { add(3, "another name: " + w) } }
        // "It's Hari's cat" came out as हरि बिरालो हो।: Hari is a cat.
        for (a, b) in zip(Self.sentences(english), reply.split(whereSeparator: { "।?!".contains($0) }).filter({ !$0.allSatisfy(\.isWhitespace) })) where a.range(of: Self.owner, options: .regularExpression) != nil && !Self.nepali(String(b)).map(Self.plain).contains(where: { p in Self.whose.contains { p.hasSuffix(scalars: $0) } || Self.ours.contains { p.hasPrefix(scalars: $0) } }) { add(3, "whose is it?") }
        // "Make sure you take medicine" came out as औषधि खानु हुँदैन, which forbids it.
        for (a, b) in zip(Self.sentences(english), reply.split(whereSeparator: { "।?!".contains($0) }).filter({ !$0.allSatisfy(\.isWhitespace) })) where isOpposite(a, String(b)) { add(3, "says the opposite") }
        // And when it's about the learner: गयौ, not गयो. "How far did you go?"
        if says == "2m" { for (a, b) in zip(Self.sentences(english), reply.split(whereSeparator: { "।?!".contains($0) }).filter({ !$0.allSatisfy(\.isWhitespace) })) where a.range(of: "\\b(did|do|have|are|were|will) you\\b", options: [.regularExpression, .caseInsensitive]) != nil {
            guard let v = Self.nepali(String(b)).reversed().first(where: { let p = Self.plain($0); return !["न", "नि", "त"].contains(p) && !self.tags(p).isEmpty }) else { continue }
            let l = Self.plain(String(b)); if tags(Self.plain(v)).isDisjoint(with: [.timi, .low, .order, .nobody]), !toYou.contains(Self.plain(v)), !["तिमीलाई", "तिम्रो"].contains(where: { l.contains(Self.plain($0)) }) { add(2, "not about them: " + v) }
        } }
        // And when it isn't about the learner: "Just around the block." is गएँ, not गयौ.
        if says == "2m", !reply.contains("?") { for (a, b) in zip(Self.sentences(english), reply.split(whereSeparator: { "।?!".contains($0) }).filter({ !$0.allSatisfy(\.isWhitespace) })) where a.range(of: "\\b(?:you|your|yourself|let's)\\b|\\?", options: [.regularExpression, .caseInsensitive]) == nil {
            guard let v = Self.nepali(String(b)).reversed().first(where: { let p = Self.plain($0); return !["न", "नि", "त"].contains(p) && !self.tags(p).isEmpty }), tags(Self.plain(v)) == .timi, ["यौ", "छौ"].contains(where: { v.hasSuffix(scalars: $0) }) else { continue }; add(3, "not about you: " + v)
        } }
        let me = Set(ps).subtracting(small)
        for old in mine.suffix(6) {
            let both = me.intersection(Set(Self.nepali(old).map(Self.plain)).subtracting(small)).count
            if !me.isEmpty, Double(both) / Double(me.count) > 0.6, both > 1 { add(4, "said before: " + old); break }
        }
        let runs = { (q: [String]) -> Set<String> in q.count < 3 ? [] : Set((0...(q.count - 3)).map { q[$0..<$0 + 3].joined(separator: " ") }) }
        let seen = runs(ps).intersection(mine.suffix(8).reduce(into: Set<String>()) { $0.formUnion(runs(Self.nepali($1).map(Self.plain))) })
        if let s = seen.min(by: { $0.unicodeScalars.lexicographicallyPrecedes($1.unicodeScalars) }) { add(3, "words said before: " + s) }
        if mine.contains(reply.trimmingCharacters(in: .whitespacesAndNewlines)) { add(6, "the same again") }
        if let a = again(english, after: talk) { add(3, "again about: " + a) }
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
