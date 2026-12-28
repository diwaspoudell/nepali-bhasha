import Foundation

/// What one person has in their head for the next answer.
public struct Head: Sendable, Equatable {
    public var when = "", day: [String] = [], wants: [String] = [], kept: [String] = [], heard: [String] = [], aim = ""
    /// Who they are to the learner (one of the relatives of the course), and what everybody is called in this family.
    public var bond: String?, calls: [String: String] = [:]
    public init(when: String = "", day: [String] = [], wants: [String] = [], kept: [String] = [], heard: [String] = [], aim: String = "", bond: String? = nil, calls: [String: String] = [:]) { self.bond = bond; self.calls = calls; self.when = when; self.day = day; self.wants = wants; self.kept = kept; self.heard = heard; self.aim = aim }
}

/// Everybody in the family is an agent of their own: a character that lasts, days that differ, and a memory of what they and the learner told each other.
/// Nobody knows what only somebody else was told. What's fit to pass on goes on the family's one list, with whom it came from. It all stays on this iPhone, and the learner can wipe it.
/// The same as tools/talk/agent.py, where it was tried.
public struct Household: Codable, Sendable, Equatable {
    public struct Kept: Codable, Sendable, Equatable { public var byLearner: Bool, english: String, day: String }
    public struct Member: Codable, Sendable, Equatable { public var kept: [Kept] = [], days: [String: [String]] = [:], talks = 0 }
    public struct Passed: Codable, Sendable, Equatable { public var from: String, english: String, day: String }
    /// Said by the learner, never guessed: who each person is to them, and what they call each other. Set by the app before a talk.
    public var bonds: [String: String] = [:], calls: [String: String] = [:]
    public private(set) var members: [String: Member] = [:], family: [Passed] = []
    /// Talks that are over and that nobody has gone through yet.
    public struct Owed: Codable, Sendable, Equatable { public var who: String, turns: [TalkTurn], at: Date }
    public private(set) var owed: [Owed] = []
    mutating func owe(_ who: String, _ t: [TalkTurn], _ at: Date) { owed = (owed + [Owed(who: who, turns: Array(t.suffix(40)), at: at)]).suffix(3) }
    mutating func paid() { owed.removeFirst() }
    /// What somebody would open with, thought of before the learner comes, so that they speak as soon as it's tapped. It's for that part of the day, and for the words the two of them use.
    public struct Ready: Codable, Sendable, Equatable { public var line: Line, when: String, bond: String?, call: String?, level: String }
    private var ready: [String: Ready]? // not there in what builds before 23 wrote down
    static let most = 40
    public init() {}
    public var isEmpty: Bool { members.values.allSatisfy(\.kept.isEmpty) && family.isEmpty }
    /// The learner wants this person to forget, or everybody. What was passed on from them goes too.
    public mutating func forget(_ who: String? = nil) { if let who { ready?[who] = nil; members[who] = nil; family.removeAll { $0.from == who }; owed.removeAll { $0.who == who } } else { members = [:]; family = []; owed = []; ready = nil } }
    mutating func getReady(_ who: String, _ l: Line, _ level: String, _ now: Date, _ c: Calendar) { ready = ready ?? [:]; ready?[who] = Ready(line: l, when: Self.when(now, c), bond: bonds[who], call: calls[who], level: level) }
    /// Whether there's still something to open with.
    public func opening(_ who: String, _ level: String, _ now: Date = Date(), _ c: Calendar = .current) -> Line? {
        guard let r = ready?[who], r.when == Self.when(now, c), r.bond == bonds[who], r.call == calls[who], r.level == level else { return nil }; return r.line
    }
    /// It's said now, and never again.
    mutating func opened(_ who: String) { ready?[who] = nil }

    static func key(_ d: Date, _ c: Calendar) -> String { let p = c.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", p.year!, p.month!, p.day!) }
    static func when(_ d: Date, _ c: Calendar) -> String {
        let p = c.dateComponents([.weekday, .day, .month, .hour], from: d), h = p.hour!
        let days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"], months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
        return "\(days[p.weekday! - 1]), \(p.day!) \(months[p.month! - 1]), " + (h < 7 ? "early morning" : h < 11 ? "morning" : h < 15 ? "midday" : h < 18 ? "afternoon" : h < 21 ? "evening" : "night")
    }
    static func ago(_ day: String, _ now: Date, _ c: Calendar) -> String {
        let p = day.split(separator: "-").compactMap { Int($0) }; guard p.count == 3, let d = c.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) else { return "some time ago" }
        let n = c.dateComponents([.day], from: d, to: c.startOfDay(for: now)).day ?? 0
        return n < 1 ? "earlier today" : n == 1 ? "yesterday" : n < 14 ? "\(n) days ago" : "some weeks ago"
    }

    // MARK: their day

    /// What to ask the model for this person's day. Nil when today is already thought up: then it stays so.
    func dayRequest(_ who: String, _ now: Date, _ r: TalkRules, _ c: Calendar) -> Request? {
        let m = members[who] ?? Member(); guard m.days[Self.key(now, c)] == nil else { return nil }
        let (a, b) = Self.drawn(who, now, r, c)
        return Request(system: r.whoIs(who, me(who)) + r.file.day.replacing("{when}", with: Self.when(now, c)).replacing("{a}", with: a).replacing("{b}", with: b), messages: [Part("Your day.")], warmth: 0.9, most: 90)
    }
    /// What this day is about: two things out of all that a day can be about, worked out from the date alone. What happened, the model makes up.
    static func drawn(_ who: String, _ now: Date, _ r: TalkRules, _ c: Calendar) -> (String, String) {
        let p = c.dateComponents([.year, .month, .day], from: now); var g = Calendar(identifier: .gregorian); g.timeZone = TimeZone(identifier: "UTC")!
        let days = 730_486 + g.dateComponents([.day], from: Date(timeIntervalSinceReferenceDate: 0), to: g.date(from: DateComponents(year: p.year, month: p.month, day: p.day))!).day! // counted from the year 1, as Python does
        let a = r.file.areas, n = days * 2 + (who == "buwa" ? 7 : 0); return (a[n * 5 % a.count], a[(n + 1) * 5 % a.count])
    }
    mutating func keepDay(_ who: String, _ text: String, _ now: Date, _ c: Calendar) {
        let all = text.split(separator: "\n").map { String($0.drop { $0.isWhitespace || $0.isNumber || "-*•.)".contains($0) }).trimmingCharacters(in: .whitespaces) }.filter { (3...18).contains($0.split(separator: " ").count) }.prefix(2).filter { $0.hasPrefix("I ") }
        var m = members[who] ?? Member(); m.days[Self.key(now, c)] = Array(all); while m.days.count > 14 { m.days[m.days.keys.min()!] = nil }; members[who] = m
    }

    // MARK: what they know

    /// What's in their head for a whole talk: who, today, what's on their mind, the newest of what was told, and what they heard at home.
    func head(_ who: String, _ now: Date, _ r: TalkRules, _ c: Calendar) -> Head {
        let m = members[who] ?? Member()
        return Head(when: Self.when(now, c), day: m.days[Self.key(now, c)] ?? [], wants: r.people[who]!.wants, kept: m.kept.suffix(6).map { told($0, now, c) },
                    heard: family.filter { $0.from != who }.suffix(3).map { "\(r.file.names[$0.from]!) told you (\(Self.ago($0.day, now, c))) about the person you talk to now: \($0.english)" }, bond: bonds[who], calls: calls)
    }
    private func told(_ k: Kept, _ now: Date, _ c: Calendar) -> String { "\(k.byLearner ? "They told you" : "You told them") (\(Self.ago(k.day, now, c))): \(k.english)" }
    /// What comes back to them because of the line just said: what's nearest to it, and what the learner told lately when the line looks back.
    func recall(_ who: String, _ now: Date, _ talk: [TalkTurn], _ r: TalkRules, _ c: Calendar) -> [String] {
        let l = talk.last?.text ?? "", kept = members[who]?.kept ?? []
        let lately: [String] = talk.compactMap(\.english).filter { !$0.isEmpty }.suffix(2), words: [String] = r.words(in: l).map { $0[1] }
        let line = r.meaning(([l] + words + lately).joined(separator: " "))
        var got: [Kept] = r.looksBack(l) ? Array(kept.filter(\.byLearner).suffix(4)) : []
        let score: [Int] = kept.map { TalkRules.bag($0.english).intersection(line).count }
        let order: [Int] = kept.indices.sorted { a, b in score[a] == score[b] ? a < b : score[a] > score[b] }
        for i in order.prefix(2) where score[i] > 0 && !got.contains(kept[i]) { got.append(kept[i]) }
        return got.map { told($0, now, c) }
    }
    private func me(_ who: String) -> Head { Head(bond: bonds[who], calls: calls) }

    // MARK: after a talk

    func rememberRequest(_ who: String, _ talk: [TalkTurn], _ r: TalkRules) -> Request {
        let said = talk.filter { !$0.isLearner }.flatMap { t in ((t.means ?? "").isEmpty ? [] : ["They: \(t.means!)"]) + ["I: \(t.english ?? "")"] }
        return Request(system: r.whoIs(who, me(who)) + r.file.remember, messages: [Part(said.joined(separator: "\n"))], warmth: 0.2, most: 130)
    }
    /// Keeps what's new, and gives back what the learner told.
    mutating func keep(_ who: String, _ text: String, _ now: Date, _ r: TalkRules, _ c: Calendar) -> [String] {
        var m = members[who] ?? Member(), new: [Kept] = []
        for l in text.split(separator: "\n") {
            let l = l.drop { !$0.isLetter }; let first = l.prefix { $0.isLetter }, isLearner = first == "They"; guard isLearner || first == "I" else { continue }
            let t = String(l.dropFirst(first.count).drop { $0 == ":" || $0.isWhitespace }).trimmingCharacters(in: .whitespaces)
            if !t.isEmpty, !t.lowercased().hasPrefix("asked"), !t.lowercased().hasPrefix("they asked"), new.count < 5, !new.contains(where: { r.isSame(t, $0.english) }) {
                m.kept.removeAll { r.isSame(t, $0.english) || r.isSame($0.english, t) } // what's newer takes the place of what it's about: was buying, has bought
                new.append(Kept(byLearner: isLearner, english: t, day: Self.key(now, c)))
            }
        }
        m.kept = Array((m.kept + new).suffix(Self.most)); m.talks += 1; members[who] = m
        return new.filter(\.byLearner).map(\.english)
    }
    static let asked = "asked you to tell nobody: "
    /// What may be mentioned at home: nothing that shares a word with what they asked to keep quiet, on this day or an earlier one.
    func openToAll(_ who: String, _ told: [String], _ r: TalkRules) -> [String] {
        let quiet: [Set<String>] = (members[who]?.kept ?? []).filter { $0.english.hasPrefix(Self.asked) }.map { r.meaning(String($0.english.dropFirst(Self.asked.count))) }
        return told.filter { t in let words = TalkRules.bag(t); return !quiet.contains { !$0.isDisjoint(with: words) } }
    }
    /// They asked to tell nobody. No model is trusted with that: it's kept as such, and from this talk nothing is passed on at home.
    mutating func hush(_ who: String, _ talk: [TalkTurn], _ now: Date, _ r: TalkRules, _ c: Calendar) -> Bool {
        var before = ""
        for (i, t) in talk.enumerated() where t.isLearner {
            let means: String = i + 1 < talk.count ? talk[i + 1].means ?? "" : ""
            guard r.isHush(t.text) || r.isHush(means) else { before = means; continue }
            let what = [before, means].first { !$0.isEmpty } ?? "what you talked about"
            members[who, default: Member()].kept.append(Kept(byLearner: true, english: Self.asked + what, day: Self.key(now, c))); return true
        }
        return false
    }
    static func passRequest(_ who: String, _ told: [String], _ r: TalkRules) -> Request {
        let other = r.file.names.first { $0.key != who }?.value ?? ""
        return Request(system: r.file.pass.replacing("{me}", with: r.file.names[who]!).replacing("{them}", with: "someone younger in the family").replacing("{other}", with: other), messages: [Part(told.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n"))], warmth: 0, most: 12)
    }
    mutating func pass(_ who: String, _ told: [String], _ answer: String, _ now: Date, _ c: Calendar) {
        for i in Set(answer.compactMap(\.wholeNumberValue)).sorted() where (1...told.count).contains(i) { family.append(Passed(from: who, english: told[i - 1], day: Self.key(now, c))) }
        family = Array(family.suffix(Self.most))
    }

}

extension TalkRules {
    func whoIs(_ who: String, _ m: Head) -> String { let p = file.people[who]!; return "\(filled(who, p.who, m)) You are \(p.how). \(p.always.joined(separator: " ")) These days: \(p.wants.joined(separator: " "))" }
}
