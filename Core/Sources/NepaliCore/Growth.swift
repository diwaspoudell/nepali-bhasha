import Foundation

/// What a learner can come to do in a talk: the lessons, each with a few abilities, and for each the pattern that notices it. The same rules as tools/talk/ability.py, on the same file.
/// The person never gets a line of it, only an English topic for one ability, as something on their mind.
public struct TalkCourse: Sendable {
    public struct Ability: Decodable, Sendable {
        /// `can` follows "You managed to". `with`: only where there are such people, so nobody at home is led to it.
        public var id, can, shows: String, topics: [String], needs: [String], with: String?, to: String?, offer: [String]?, short: String?
    }
    struct Lesson: Decodable, Sendable { var id: String, step: Int, title: String, abilities: [Ability] }
    /// A little word that holds a talk together, explained once after a talk in which the person said it. The line is a checked one, never the person's own.
    public struct Small: Decodable, Sendable { public var id, word, shows, says, line: String }
    private struct File: Decodable { var wants: [String: [String]], lessons: [Lesson], small: [Small] }

    public static let shared: TalkCourse = { do { return try TalkCourse(Data(contentsOf: Bundle.module(named: "abilities")), firsts: Data(contentsOf: Bundle.module(named: "firsts"))) } catch { fatalError("abilities.json can't be read: \(error)") } }()
    /// In the course's order.
    public let order: [String]
    public let small: [Small]
    let lessons: [Lesson], wants: [String: [String]], all: [String: (lesson: Int, ability: Ability)]
    private let patterns: [String: NSRegularExpression], answers: [(String, NSRegularExpression)], shorts: [String: NSRegularExpression], little: [String: NSRegularExpression]

    /// For every topic of an ability, in the same order, what the person opens with: Nepali and English. From design/talk/firsts.txt.
    let firsts: [String: [[String]]]

    init(_ d: Data, firsts x: Data) throws {
        firsts = try JSONDecoder().decode([String: [[String]]].self, from: x)
        let f = try JSONDecoder().decode(File.self, from: d); lessons = f.lessons; wants = f.wants; small = f.small; little = try Dictionary(uniqueKeysWithValues: f.small.map { ($0.id, try NSRegularExpression(pattern: Self.starts($0.shows))) })
        var o: [String] = [], a: [String: (lesson: Int, ability: Ability)] = [:], p: [String: NSRegularExpression] = [:], t: [(String, NSRegularExpression)] = [], h: [String: NSRegularExpression] = [:]
        for (i, l) in f.lessons.enumerated() { for x in l.abilities { o.append(x.id); a[x.id] = (i, x); p[x.id] = try NSRegularExpression(pattern: Self.starts(x.shows)); if let to = x.to { t.append((x.id, try NSRegularExpression(pattern: to, options: [.caseInsensitive]))) }; if let y = x.short { h[x.id] = try NSRegularExpression(pattern: Self.starts(y)) } } } // a pattern begins where a word begins
        order = o; all = a; patterns = p; answers = t; shorts = h
    }
    private static func starts(_ p: String) -> String { "(?:^|(?<= ))(?:" + plain(p) + ")" }
    /// The first little word in what the person said that hasn't been explained yet.
    func smallWord(in lines: [String], but: [String]) -> String? {
        let p = lines.flatMap(Self.parts); return small.first { x in !but.contains(x.id) && p.contains { little[x.id]!.firstMatch(in: $0, range: NSRange($0.startIndex..., in: $0)) != nil } }?.id
    }
    public subscript(_ id: String) -> Ability? { all[id]?.ability }

    private static let same: [UnicodeScalar: UnicodeScalar] = ["\u{901}": "\u{902}", "\u{940}": "\u{93F}", "\u{942}": "\u{941}", "\u{908}": "\u{907}", "\u{90A}": "\u{909}", "\u{910}": "\u{90F}"]
    /// Spelled in the one plain way that the patterns are compared in: long and short vowels the same, no joiners.
    static func plain(_ s: String) -> String {
        var u = String.UnicodeScalarView(); for c in s.unicodeScalars where c.value != 0x200D && c.value != 0x200C { u.append(same[c] ?? c) }
        return String(u).replacingOccurrences(of: "\u{931}\u{94D}", with: "\u{930}\u{94D}", options: .literal).replacingOccurrences(of: "\u{94D}\u{930}\u{94D}?\u{92F}\u{94C}", with: "\u{930}\u{94D}\u{92F}\u{94C}", options: .regularExpression).replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    /// The sentences of a line, only what's Nepali in them. "$" in a pattern is the end of one.
    private static func parts(_ line: String) -> [String] {
        line.unicodeScalars.split { "।?!…".unicodeScalars.contains($0) }.compactMap { p in
            var u = String.UnicodeScalarView(); for c in p { u.append((0x900...0x963).contains(c.value) ? c : " ") }; let s = plain(String(u)); return s.isEmpty ? nil : s
        }
    }
    /// What the line shows, and the words that show it. `asked`: what the person had just said, in English. "It's fine" says how you are only when that was the question.
    func matches(_ line: String, asked: String = "") -> [String: String] {
        let p = Self.parts(line); var out: [String: String] = [:]
        if let k = answering(asked), let x = shorts[k], let m = p.lazy.compactMap({ s in x.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)).map { NSString(string: s).substring(with: $0.range) } }).first { out[k] = m.trimmingCharacters(in: .whitespaces) }
        for (k, x) in patterns { for s in p { if let m = x.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) { out[k] = NSString(string: s).substring(with: m.range).trimmingCharacters(in: .whitespaces); break } } }
        return out
    }
    public func shown(_ line: String) -> [String] { let m = matches(line); return order.filter { m[$0] != nil } }
    /// What somebody would do who answers this, in English: "Did you eat?" wants to hear whether you've eaten.
    func answering(_ english: String) -> String? { answers.first { $0.1.firstMatch(in: english, range: NSRange(english.startIndex..., in: english)) != nil }?.0 }
    /// Whether these words were in a line already. A pattern may end inside a word, and even inside a letter as Swift counts them, so it's looked for by code.
    static func has(_ words: String, in line: String) -> Bool { parts(line).contains { (" " + $0).range(of: " " + words, options: .literal) != nil } }
}

/// How far a learner is. It counts talks, never days, and it's about what they said by themselves.
public struct Growth: Codable, Sendable, Equatable {
    /// 1: said with help. 2: alone. 3: alone in two places, so with another person or about something else.
    public struct Mark: Codable, Sendable, Equatable { public var state = 0, places: [String] = [], last = 0, gap = 0 }
    public private(set) var n = 0, marks: [String: Mark] = [:], tried: [String: Int] = [:]
    /// What each of them had on their mind in the talks before: a week later the neighbour's cat is still there. And how many talks an aim had, and how many in a row it didn't come off. Not there in what older versions kept.
    private var told: [String: [String]]?, times: [String: Int]?, missed: [String: Int]?
    /// A talk that was left after a line or two counts for nothing, but it began, and the next one shouldn't begin with the same words. What the last talk began for, and how many beginnings were used up that way.
    private var begun: String?, turns: [String: Int]?
    /// What the last talk was to make room for.
    public private(set) var last: String?
    /// What they managed alone for the first time in the last talk, and who it was with.
    public private(set) var new: [String] = [], who = ""
    /// Little words that were explained, and the one after the last talk. One thing is said after a talk, so only when they managed nothing new.
    private var words: [String]?, word: String?
    public init() {}

    private static let gaps = [2, 4, 8, 16]
    /// An aim that didn't come off is left alone for so many talks, so nobody is led to the same thing over and over. Each time longer: somebody who struggles gets on to something else.
    private static let rests = [4, 9, 19, 39]
    public func at(_ k: String) -> Int { marks[k]?.state ?? 0 }

    /// After a talk. `place` is who it was with and what about.
    public mutating func note(_ who: String, _ place: String, alone: Set<String>, helped: Set<String> = [], aim: String? = nil, heard: [String] = [], _ c: TalkCourse = .shared) {
        if let aim { if let t = topic(aim, c), let x = Self.fact(t) { told = (told ?? [:]).merging([who: [x]]) { Array(($0 + $1).suffix(12)) } }; tried[aim] = n; last = aim; times = (times ?? [:]).merging([aim: 1], uniquingKeysWith: +); let m = missed?[aim] ?? 0; missed = (missed ?? [:]).merging([aim: alone.union(helped).contains(aim) ? 0 : m + 1]) { $1 } }
        self.who = who; new = c.order.filter { alone.contains($0) && at($0) < 2 }
        word = new.isEmpty ? c.smallWord(in: heard, but: words ?? []) : nil; if let word { words = (words ?? []) + [word] }
        for k in alone.union(helped) {
            var x = marks[k] ?? Mark()
            if alone.contains(k) {
                if !x.places.contains(place), x.places.count < 2 { x.places.append(place) }
                x.gap = x.state >= 2 ? min(x.gap + 1, Self.gaps.count - 1) : 0; x.state = x.places.count > 1 ? 3 : 2
            } else { x.state = max(x.state, 1); x.gap = 0 }
            x.last = n; marks[k] = x
        }
        n += 1
    }
    /// What the next talk makes room for: step 1 first, then the lessons of what the learner wants, then the rest in the course's order. Never one of `but`.
    public func next(_ wants: [String] = [], but: Set<String> = [], _ c: TalkCourse = .shared) -> String? {
        let want = wants.flatMap { c.wants[$0] ?? [] }, place = Dictionary(uniqueKeysWithValues: c.order.enumerated().map { ($1, $0) })
        let rank = { (k: String) -> (Int, Int, Int) in let l = c.lessons[c.all[k]!.lesson]; return (l.step == 1 ? 0 : 1, want.firstIndex(of: l.id) ?? 99, place[k]!) }
        let may = c.order.filter { k in let a = c.all[k]!.ability; return a.with == nil && !but.contains(k) && a.needs.allSatisfy { at($0) > 0 || (missed?[$0] ?? 0) > 1 } } // two misses open what comes after it too, or somebody who struggles gets the same two aims for ever
        let fades = { (k: String) -> Bool in guard let x = marks[k], x.state > 1 else { return false }; return n - x.last > Self.gaps[x.gap] }, rested = { (k: String) in n - (tried[k] ?? -99) > Self.rests[min(max(missed?[k] ?? 0, 1), Self.rests.count) - 1] }
        let ready = may.filter { at($0) < 2 }.sorted { rank($0) < rank($1) }, again = may.filter { at($0) == 2 || fades($0) }.sorted { (marks[$0]!.last, place[$0]!) < (marks[$1]!.last, place[$1]!) }
        let (a, b) = n % 3 == 2 ? (again, ready) : (ready, again) // every third talk belongs to something they've said before
        return a.first(where: rested) ?? b.first(where: rested) ?? a.first ?? b.first ?? may.first
    }
    /// Of what was on their mind only what happened stays: not what they wondered, and not how to begin.
    static func fact(_ t: String) -> String? { t.range(of: "\\b(wonder|don't know|didn't know|aren't sure|isn't sure|can't decide|would like|You'd|you'd|You want|your mind)\\b", options: .regularExpression) != nil ? nil : t.components(separatedBy: " Begin ")[0] }
    func told(_ who: String) -> [String] { told?[who] ?? [] }
    /// What the person has on their mind when a talk makes room for this. Another time it's mostly something else, and it stays the same until such a talk was held.
    func topic(_ k: String, _ c: TalkCourse = .shared) -> String? { c[k].map { $0.topics[place(k) % $0.topics.count] } }
    private func place(_ k: String) -> Int { (times?[k] ?? 0) + (turns?[k] ?? 0) }
    mutating func begins(_ k: String) {
        let now = { (g: Growth) in "\(k) \(g.times?[k] ?? 0)" }; if begun == now(self) { turns = (turns ?? [:]).merging([k: 1], uniquingKeysWith: +) }; begun = now(self)
    }
    /// A line for that, in case nobody had time to think of one: written beforehand, and read by two of us.
    func first(_ k: String, _ c: TalkCourse = .shared) -> Line? {
        guard let x = c.firsts[k], !x.isEmpty else { return nil }; let l = x[place(k) % x.count]; return Line(ne: l[0], ro: Sounds.latin(l[0]), en: l[1])
    }
    /// The little word to explain after the last talk, with a checked line that has it.
    public func explains(_ c: TalkCourse = .shared) -> String? {
        guard let x = c.small.first(where: { $0.id == word }), let l = Checked.shared.meaning(of: x.line) else { return nil }
        return "You heard \(x.word), \u{201C}\(Sounds.latin(x.word))\u{201D}. \(x.says): \(l.ne) \(l.en.prefix(1).uppercased() + l.en.dropFirst())" + ("?!.".contains(l.en.last ?? ".") ? "" : ".")
    }
    /// What there is to say after a talk: what they did for the first time, and what to try next. Nothing when nothing was new.
    public func says(next: String?, _ c: TalkCourse = .shared) -> String? {
        guard !new.isEmpty else { return nil }
        let all = (new.filter { $0 == last } + new.filter { $0 != last }).compactMap { c[$0]?.can }, more = all.count - 2
        return "You managed to \(all.prefix(2).joined(separator: " and ")), on your own for the first time" + (more > 0 ? ", and \(more) other \(more == 1 ? "thing" : "things") too." : ".") + (next.flatMap { c[$0]?.can }.map { " Next, try to \($0)." } ?? "")
    }
}

/// What the app noticed in the talk that's going on.
struct Noticing: Codable, Equatable {
    private(set) var alone: Set<String> = [], helped: Set<String> = [], count = 0
    /// Lines the app has shown: the answers to "How do I say …?", and how a line is usually said.
    private var shown: [String] = []
    /// The learner's own line. With help, when a line that shows the same was on the screen in this talk, or when the person had just these words before.
    mutating func hear(_ line: String, after theirs: [String], isAsking: Bool, asked: String = "", _ c: TalkCourse = .shared) {
        count += 1; let given = Set(shown.flatMap(c.shown))
        for (k, words) in c.matches(line, asked: asked) where c[k]?.with != "child" && (!isAsking || k == "meaning") { // there's no child at home yet, so तिमी is no sign of anything
            if given.contains(k) || theirs.contains(where: { TalkCourse.has(words, in: $0) }) { if !alone.contains(k) { helped.insert(k) } } else { alone.insert(k); helped.remove(k) }
        }
    }
    mutating func show(_ line: String) { shown.append(line) }
}
