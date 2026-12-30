import Foundation

/// What one person has in their head for a whole talk. What a line brings up comes with that line (`Memory`), so the rest is empty.
public struct Head: Sendable, Equatable {
    public var when = "", day: [String] = [], wants: [String] = [], kept: [String] = [], heard: [String] = [], aim = ""
    /// Who they are to the learner (one of the relatives of the course), and what everybody is called in this family.
    public var bond: String?, calls: [String: String] = [:]
    public init(when: String = "", day: [String] = [], wants: [String] = [], kept: [String] = [], heard: [String] = [], aim: String = "", bond: String? = nil, calls: [String: String] = [:]) { self.bond = bond; self.calls = calls; self.when = when; self.day = day; self.wants = wants; self.kept = kept; self.heard = heard; self.aim = aim }
}

/// Everybody in the family is an agent of their own: a character that lasts, days that differ, and what they and the learner told each other, all of it in one `Memory`.
/// Nobody knows what only somebody else was told, until it's passed on at home. It all stays on this iPhone, and the learner can wipe it.
public struct Household: Codable, Sendable, Equatable {
    /// `kept` and `family` are what builds before 23 wrote down, in a model's words. `movedIn` puts them into the memory.
    public struct Kept: Codable, Sendable, Equatable { public var byLearner: Bool, english: String, day: String }
    public struct Member: Codable, Sendable, Equatable { public var kept: [Kept] = [], days: [String: [String]] = [:], talks = 0 }
    public struct Passed: Codable, Sendable, Equatable { public var from: String, english: String, day: String }
    /// Said by the learner, never guessed: who each person is to them, and what they call each other. Set by the app before a talk.
    public var bonds: [String: String] = [:], calls: [String: String] = [:]
    public private(set) var members: [String: Member] = [:], family: [Passed] = []
    private var kept: FamilyMemory? // not there in what builds before 23 wrote down
    public internal(set) var memory: FamilyMemory { get { kept ?? FamilyMemory() } set { kept = newValue } }
    /// Talks that are over and of which nothing was passed on at home yet. Builds before 23 left the turns here, and nothing in the memory.
    public struct Owed: Codable, Sendable, Equatable { public var who: String, turns: [TalkTurn], at: Date; var talk: Int? }
    public private(set) var owed: [Owed] = []
    mutating func owe(_ who: String, _ talk: Int, _ at: Date) { if !owed.contains(where: { $0.talk == talk }) { owed = (owed + [Owed(who: who, turns: [], at: at, talk: talk)]).suffix(5) } }
    mutating func paid() { owed.removeFirst() }
    /// What an earlier build kept, moved into the memory. Nothing of it gets lost.
    public func movedIn(_ r: TalkRules = .shared, _ c: Calendar = .current) -> Household {
        var h = self; guard members.values.contains(where: { !$0.kept.isEmpty }) || !family.isEmpty || owed.contains(where: { $0.talk == nil }) else { return h }
        var m = FamilyMemory(); let others = { (who: String) in r.people.keys.filter { $0 != who }.sorted() }
        for (who, x) in members.sorted(by: { $0.key < $1.key }) {
            for k in x.kept { let isQuiet = k.english.hasPrefix(Self.asked); m.add(FamilyMemory.Kept(ne: "", en: isQuiet ? String(k.english.dropFirst(Self.asked.count)) : k.english, by: k.byLearner ? "them" : who, knows: [who], day: k.day, talk: 0, secret: isQuiet)) }
            h.members[who]!.kept = []
        }
        for f in family { if let i = m.all.firstIndex(where: { $0.en == f.english && $0.knows == [f.from] }) { m.pass(i, from: f.from, to: others(f.from)) } else { m.add(FamilyMemory.Kept(ne: "", en: f.english, by: "them", knows: others(f.from), day: f.day, talk: 0, via: f.from)) } }
        h.family = []
        for i in h.owed.indices where h.owed[i].talk == nil {
            let o = h.owed[i], t = Int(o.at.timeIntervalSince1970); for (n, x) in o.turns.enumerated() { m.keep(x, n + 1 < o.turns.count && x.isLearner ? o.turns[n + 1].means ?? "" : x.english ?? "", with: o.who, day: Self.key(o.at, c), talk: t, r) }
            h.owed[i].turns = []; h.owed[i].talk = t
        }
        for k in memory.all { m.add(k) }; h.memory = m; return h
    }
    /// What somebody would open with, thought of before the learner comes, so that they speak as soon as it's tapped. It's for that part of the day, and for the words the two of them use.
    public struct Ready: Codable, Sendable, Equatable { public var line: Line, when: String, bond: String?, call: String?, level: String, aim: String? }
    private var ready: [String: Ready]? // not there in what builds before 23 wrote down
    /// How far the learner is with all of them together. It's no memory of anybody, so it stays when they forget.
    private var grown: Growth? // not there in what builds before 26 wrote down
    public private(set) var growth: Growth { get { grown ?? Growth() } set { grown = newValue } }
    public init() {}
    public var isEmpty: Bool { memory.all.isEmpty && members.values.allSatisfy(\.kept.isEmpty) && family.isEmpty }
    /// The learner wants this person to forget, or everybody. What was passed on from them goes too.
    public mutating func forget(_ who: String? = nil) { memory.forget(who); if let who { ready?[who] = nil; members[who] = nil; family.removeAll { $0.from == who }; owed.removeAll { $0.who == who } } else { members = [:]; family = []; owed = []; ready = nil } }
    mutating func getReady(_ who: String, _ l: Line, _ level: String, aim: String?, _ now: Date, _ c: Calendar) { ready = ready ?? [:]; ready?[who] = Ready(line: l, when: Self.when(now, c), bond: bonds[who], call: calls[who], level: level, aim: aim) }
    /// Whether there's still something to open with.
    public func opening(_ who: String, _ level: String, _ now: Date = Date(), _ c: Calendar = .current) -> Line? {
        guard let r = ready?[who], r.when == Self.when(now, c), r.bond == bonds[who], r.call == calls[who], r.level == level, r.aim == nil || r.aim != growth.last else { return nil }; return r.line
    }
    /// It's said now, and never again.
    mutating func opened(_ who: String) { ready?[who] = nil }

    /// What a talk with this person makes room for: what they were getting ready for already, or the next thing that's nobody else's.
    func aim(_ who: String, _ wants: [String]) -> String? {
        if let a = ready?[who]?.aim, a != growth.last { return a }; return growth.next(wants, but: Set((ready ?? [:]).filter { $0.key != who }.compactMap(\.value.aim) + [growth.last].compactMap { $0 }))
    }
    mutating func grow(_ who: String, _ x: Noticing, aim: String?, about: String, heard: [String] = []) {
        var g = growth; g.note(who, [who, aim ?? "", about].joined(separator: "/"), alone: x.alone, helped: x.helped, aim: x.count > 2 || aim.map(x.alone.contains) == true ? aim : nil, heard: heard); growth = g // two lines were no chance to get there
    }
    /// One sentence after a talk, or nothing when there was nothing new in it.
    public func afterTalk(_ wants: [String] = []) -> String? { growth.says(next: aim(growth.who, wants)) ?? growth.explains() }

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

    /// What's in their head for a whole talk: who is who, and when it is.
    func head(_ who: String, _ now: Date, _ c: Calendar) -> Head { Head(when: Self.when(now, c), bond: bonds[who], calls: calls) }
    private func me(_ who: String) -> Head { Head(bond: bonds[who], calls: calls) }
    /// One memory as the model gets it: the learner's own words, never a retelling.
    static func told(_ k: FamilyMemory.Kept, _ who: String, _ now: Date, _ r: TalkRules, _ c: Calendar) -> String {
        let day = k.day.isEmpty ? "" : " (\(ago(k.day, now, c)))", line = k.ne.isEmpty ? k.en : k.ne
        if k.by == who { return "You told them\(day): \"\(k.en.isEmpty ? line : k.en)\"" }
        if let v = k.via, v != who { return "\(r.file.names[v] ?? v) told you\(day) what they had said: \"\(line)\"" }
        return "They told you\(day): \"\(line)\"" + (k.secret ? " It's a secret between you two: the others at home don't know, and you told nobody." : "")
    }

    // MARK: after a talk

    static let asked = "asked you to tell nobody: "
    /// What may be mentioned at home, of what was said in one talk: news, no questions, and nothing that shares a word with what they ever asked to keep quiet.
    func openToAll(_ who: String, _ talk: Int, _ r: TalkRules, _ look: Recall) -> [Int] {
        let quiet = memory.all.filter { $0.secret && $0.knows.contains(who) }; if quiet.contains(where: { $0.talk == talk }) { return [] } // from a talk with a secret in it nothing goes on
        let not = quiet.map { Set(look.words($0.ne + " " + $0.en)) }
        return memory.all.indices.filter { i in let k = memory.all[i], w = look.words(k.ne + " " + k.en); return k.talk == talk && k.by == "them" && k.knows == [who] && !k.en.isEmpty && w.count > 1 && !look.isQuestion(k.ne) && !k.en.hasSuffix("?") && not.allSatisfy { $0.isDisjoint(with: w) } }
    }
    static func passRequest(_ who: String, _ told: [String], _ r: TalkRules) -> Request {
        let other = r.file.names.first { $0.key != who }?.value ?? ""
        return Request(system: r.file.pass.replacing("{me}", with: r.file.names[who]!).replacing("{them}", with: "someone younger in the family").replacing("{other}", with: other), messages: [Part(told.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n"))], warmth: 0, most: 12)
    }
    mutating func pass(_ who: String, _ told: [Int], _ answer: String, _ r: TalkRules) {
        for n in Set(answer.compactMap(\.wholeNumberValue)).sorted() where (1...told.count).contains(n) { memory.pass(told[n - 1], from: who, to: r.people.keys.filter { $0 != who }.sorted()) }
    }
}

extension FamilyMemory {
    /// One turn of a talk, as it was said. A line with nothing in it, or a "what?", isn't worth a place. Asked to tell nobody, this line and the one before it are a secret.
    mutating func keep(_ t: TalkTurn, _ english: String, with who: String, day: String, talk: Int, _ r: TalkRules) {
        if t.isLearner, r.isHush(t.text) || r.isHush(english) { if let i = all.lastIndex(where: { $0.talk == talk && $0.by == "them" }) { hush(i) }; add(Kept(ne: t.text, en: english, by: "them", knows: [who], day: day, talk: talk, secret: true)); return }
        guard !t.text.isEmpty, t.text != r.file.enter, !r.isLost(t.text), !Recall.shared.words(t.text + " " + english).isEmpty else { return }
        add(Kept(ne: t.text, en: english, by: t.isLearner ? "them" : who, knows: [who], day: day, talk: talk))
    }
}

extension TalkRules {
    func whoIs(_ who: String, _ m: Head) -> String { let p = file.people[who]!; return "\(filled(who, p.who, m)) You are \(p.how). \(p.always.joined(separator: " ")) These days: \(p.wants.joined(separator: " "))" }
}
