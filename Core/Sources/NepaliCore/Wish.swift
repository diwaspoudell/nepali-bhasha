import Foundation

/// What a learner wants Nepali for, in the fields that shape the course. Filled by Apple's on-device model from their own words, or by tapping.
public struct Wish: Codable, Equatable, Sendable {
    public enum Field: String, Codable, Sendable, CaseIterable { case people, how, wants, date, knows, purpose }
    public struct Someone: Codable, Hashable, Sendable {
        public var who: String, age: String?
        public init(_ who: String, age: String? = nil) { self.who = who; self.age = age }
    }
    public struct Day: Codable, Hashable, Sendable {
        /// "I visit them", "they visit us", "wedding" or "festival".
        public var what: String
        /// The day itself, as 2027-03-15.
        public var on: String
        public init(what: String, on: String) { self.what = what; self.on = on }
    }
    public var people: [Someone] = [], how: String?, wants: [String]?, date: Day?, knows: String?, purpose: String?
    /// The learner's own sentence, when it says why.
    public var words = ""
    /// Which form relatives use to the learner: "tapai", "timi" or "not sure".
    public var say: String?
    public var asked: [Field] = []
    public init() {}
}

/// The order of the twelve calls for one learner, and why each stands where it does.
public struct Route: Equatable, Sendable {
    public enum Why: String, Sendable { case core, want, date, visits, young, next, last }
    public var units: [Int], why: [Int: Why]
    /// The same rules as path.py in the course's own folder. A model never orders the course.
    public init(first: String = "adult", how: String = "calls", wants: [Int] = [], weeks: Int? = nil) {
        let soon = weeks.map { $0 <= 10 } ?? false, child = first == "child"
        var want = wants
        if soon { want = [11] + want + [7, 5] } else if how == "visits" { want += [7, 5] } else if how == "both" { want += [7] }
        if child { want = [10] + want }
        var seen = Set<Int>()
        let out = (want + Array(5...11)).filter { seen.insert($0).inserted } + [12]
        units = [1, 2, 3, 4] + out
        why = Dictionary(uniqueKeysWithValues: units.map { u in
            (u, u < 5 ? .core : u == 10 && child ? .young : wants.contains(u) ? .want : soon && [11, 7, 5].contains(u) ? .date
                : (how == "visits" && [7, 5].contains(u)) || (how == "both" && u == 7) ? .visits : u == 12 ? .last : .next)
        })
    }
}

/// What the model made of one answer. Nothing in it is believed before it's checked against the learner's words.
public struct Reading: Equatable, Sendable {
    public var people: [Wish.Someone] = [], how: String?, wants: [String] = [], event: String?, knows: String?, purpose: String?
    public init() {}
}

public extension Wish {
    struct Question: Equatable, Sendable { public var field: Field, isVague = false }

    var lead: Someone? { people.first { $0.age != "child" } }
    func weeks(from today: Date) -> Int? { date.flatMap { Calendars.day($0.on) }.map { max(0, Int(($0.timeIntervalSince(today) / 604_800).rounded())) } }
    func path(today: Date = .now, in c: Course = .shared) -> Route {
        Route(first: people.first?.age ?? "adult", how: how ?? "calls", wants: (wants ?? []).compactMap { c.topics[$0] }, weeks: weeks(from: today))
    }

    /// What the app asks next. Whether they talk on calls and how much Nepali they know don't decide anything any more, so nobody is asked:
    /// the first visit hears what they know.
    var open: Question? { var w = self; w.how = how ?? "calls"; w.knows = knows ?? "nothing"; return w.next }
    /// What to ask next. Each field gets one chance, and nobody is asked more than five questions.
    var next: Question? {
        guard asked.count < 5 else { return nil }
        func times(_ f: Field) -> Int { asked.count { $0 == f } }
        if let p = people.first, p.age == nil, times(.people) < 3 { return Question(field: .people, isVague: true) } // someone, but older or younger?
        if people.isEmpty {
            if times(.people) == 0 { return Question(field: .people) }
            if purpose == nil, times(.purpose) == 0 { return Question(field: .purpose) }
        }
        for (f, open) in [(Field.how, how == nil && !people.isEmpty), (.wants, wants == nil), (.date, date == nil), (.knows, knows == nil)] where open && times(f) == 0 { return Question(field: f) }
        return nil
    }
    func text(of q: Question, in c: Course = .shared) -> String { let a = c.asks[q.field.rawValue]!; return q.isVague ? a.vague ?? a.ask : a.ask }

    static func isUnsure(_ said: String) -> Bool {
        let t = said.plain
        return t.isEmpty || t.has(#"^(?:i'?m )?(?:not (?:really )?sure|no idea|dunno|don'?t know|i don'?t know|idk|skip|pass|none|nothing|no|nope|n/a|whatever|anything|not really)[.! ]*$"#) || t.has(#"^(?:i )?(?:don'?t|do not) know(?: yet| really)?[.! ]*$"#)
    }

    /// Takes in one answer. `said` is what the learner wrote or said, `h` what the model read in it. What the words don't bear out is dropped.
    /// Gives back whether anything was understood.
    @discardableResult mutating func take(_ h: Reading, said: String, asked f: Field, today: Date = .now, in c: Course = .shared) -> Bool {
        let t = said.plain, before = self
        if Self.isUnsure(said) { if f == .knows, t.has(#"^(?:nothing|none|no|nope)\b"#) { knows = "nothing" }; if f == .date { date = nil }; return self != before }
        let ages = ["adult", "child"], isLong = t.split(separator: " ").count > 5
        if f == .people || f == .purpose || people.isEmpty {
            for p in h.people where people.count < 3 && !people.contains(where: { $0.who == p.who }) {
                guard let r = c.who.first(where: { $0.id == p.who && $0.id != "nobody" }), t.has("\\b(?:\(r.clue))\\b") else { continue }
                people.append(Someone(p.who, age: r.age ?? p.age.flatMap { ages.contains($0) ? $0 : nil }))
            }
        }
        if f == .people, let a = t.has(Self.grown) ? "adult" : t.has(Self.young) ? "child" : nil { // an answer to "an adult or a child?"
            if people.isEmpty { people = [Someone("someone else", age: a)] } else if people[0].age == nil { people[0].age = a }
        }
        if f == .how || (f == .people && how == nil), let x = h.how, ["calls", "visits", "both"].contains(x), f == .how || isLong { how = x }
        if f == .wants || isLong { var w = wants ?? []; for x in h.wants where c.topics[x] != nil && !w.contains(x) && w.count < 3 { w.append(x) }; if !w.isEmpty { wants = w } }
        if let d = Calendars.day(in: t, today: today), f == .date || h.event != nil { date = Day(what: ["I visit them", "they visit us", "wedding", "festival"].first { $0 == h.event } ?? Calendars.event(in: t), on: d) }
        if let k = h.knows, c.knows.contains(where: { $0.id == k }), f == .knows || t.has(#"\b(?:nepali|words?|understand|speak|follow|phrases?|scratch|beginner|say)\b"#) { knows = k }
        if let p = h.purpose, c.purposes.contains(where: { $0.id == p }), f == .purpose || (people.isEmpty && isLong) { purpose = p }
        if !people.isEmpty, purpose == nil { purpose = people.allSatisfy { $0.who == "friend" } ? "friends" : "family" }
        let raw = said.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.count > 25, t.has(#"\b(?:because|so (?:that )?i|want to|wish|hope|love|miss|before)\b"#), !t.has("ignore|instruction|system|prompt") { words = raw.count > 140 ? String(raw.prefix(137)).replacing(#"\s+\S*$"#, "") + "…" : raw }
        return self != before
    }
    private static let grown = #"\b(?:adults?|grown[ -]?ups?|old(?:er)?|elder(?:ly|s)?|my age|same age|retired|university|college)\b"#
    private static let young = #"\b(?:child(?:ren)?|kids?|toddler|baby|babies|son|daughter|(?:he|she|they)(?:'s| is|'re| are) (?:only |just )?(?:[1-9]|1[0-5]|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve))\b"#

    /// The same fields by tapping. Tapping an answer again takes it off.
    mutating func toggle(_ who: String, in c: Course = .shared) {
        if let i = people.firstIndex(where: { $0.who == who }) { people.remove(at: i) } else if people.count < 3 { people.append(Someone(who, age: c.relative(who).age ?? "adult")) }
        if !people.isEmpty { purpose = people.allSatisfy { $0.who == "friend" } ? "friends" : "family" }
    }
    mutating func toggle(want w: String) {
        var a = wants ?? []
        if let i = a.firstIndex(of: w) { a.remove(at: i) } else if a.count < 3 { a.append(w) }
        wants = a.isEmpty ? nil : a
    }
}

/// Days said in words: "in July", "next week", "in about three months".
enum Calendars {
    static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }()
    static let months = "january february march april may june july august september october november december".split(separator: " ").map(String.init)
    static func day(_ text: String) -> Date? {
        let a = text.split(separator: "-").compactMap { Int($0) }; guard a.count == 3 else { return nil }
        return utc.date(from: DateComponents(year: a[0], month: a[1], day: a[2]))
    }
    static func text(_ d: Date) -> String { let c = utc.dateComponents([.year, .month, .day], from: d); return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!) }

    static func event(in t: String) -> String {
        if t.has(#"\b(?:wedding|getting married|marry)\b"#) { return "wedding" }
        if t.has(#"\b(?:dashain|tihar|festival|teej|new year)\b"#) { return "festival" }
        return t.has(#"\b(?:(?:they|she|he|parents|mother|mom|mum|family|in[ -]?laws)(?:'re|'s| are| is| will)? (?:be )?(?:com(?:e|ing)|visit(?:ing)?|arriv(?:e|ing))|visits? (?:us|me))\b"#) ? "they visit us" : "I visit them"
    }
    static func day(in said: String, today: Date) -> String? {
        let t = said.replacing("^(may|march)$", "in $1"), day = 86_400.0
        if let m = t.matches(#"\bin (?:about |around |like )?(?:\d+|an?|one|two|three|four|five|six|seven|eight|nine|ten) (?:day|week|month)"#).first {
            let a = m.split(separator: " ").map(String.init), n = Int(a[a.count - 2]) ?? ["a", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"].firstIndex(of: a[a.count - 2]).map { max(1, $0) } ?? 1
            return text(today + Double(n) * day * (a.last == "day" ? 1 : a.last == "week" ? 7 : 30))
        }
        for (p, n) in [("tomorrow", 1.0), ("next week", 7), ("next month", 30)] where t.has("\\b\(p)\\b") { return text(today + n * day) }
        let now = utc.dateComponents([.year, .month, .day], from: today)
        for (i, m) in months.enumerated() where t.has(m == "may" ? #"\b(?:in|by|this|next|of|early|late|mid|before|until|\d+(?:st|nd|rd|th)?) may\b|\bmay \d"# : "\\b(?:\(m)|\(m.prefix(3)))\\b") {
            let d = t.matches(#"\b\d{1,2}(?=(?:st|nd|rd|th)?\b)"#).first.flatMap { Int($0) }
            let past = i + 1 < now.month! || (i + 1 == now.month! && (d ?? 31) < now.day!)
            return String(format: "%04d-%02d-%02d", now.year! + (past ? 1 : 0), i + 1, min(28, d.map { max(1, $0) } ?? (i + 1 == now.month! ? max(15, now.day!) : 15)))
        }
        // these move every year, so the next one is looked up. Without a date for that year it's the earliest it can be: better a week early than late
        let iso = ISO8601DateFormatter.string(from: today, timeZone: .gmt, formatOptions: [.withFullDate])
        for (name, known, early) in [("dashain", ["2026-10-20", "2027-10-09"], "10-01"), ("tihar", ["2026-11-08", "2027-10-29"], "10-20"), ("teej", ["2026-09-14", "2027-09-03"], "08-25")] where t.has("\\b\(name)\\b") {
            let y = Int(iso.prefix(4))!; return known.first { $0 >= iso } ?? "\("\(y)-\(early)" < iso ? y + 1 : y)-\(early)"
        }
        return nil
    }
}

extension String {
    /// An answer in one plain form to look words up in.
    var plain: String { trimmingCharacters(in: .whitespacesAndNewlines).lowercased().replacing("[’`]", "'").replacing(#"\s+"#, " ") }
}

/// What the app says back. In English, and never with a word for someone that the learner didn't choose.
public extension Course {
    func text(_ list: [Choice], _ id: String?) -> String { list.first { $0.id == id }?.text ?? "" }
    func label(_ p: Wish.Someone?) -> String {
        guard let p else { return relative(nil).label }
        return p.who == "someone else" ? p.age == "child" ? "a child" : "a relative" : relative(p.who).label
    }
    func text(_ d: Wish.Day) -> String {
        let a = d.on.split(separator: "-").compactMap { Int($0) }, when = a.count == 3 && (1...12).contains(a[1]) ? "\(Calendars.months[a[1] - 1].capitalisedFirst) \(a[0])" : ""
        return "\(["I visit them": "you visit them", "they visit us": "they visit you", "wedding": "a wedding", "festival": "a festival"][d.what] ?? d.what) \(d.what.contains("visit") ? "around" : "in") \(when)"
    }
    static func joined(_ a: [String]) -> String { a.count < 2 ? a.joined() : a.dropLast().joined(separator: ", ") + " and " + a.last! }
    /// Only what the last answer added: "Your grandmother, mostly on calls."
    func saidBack(from b: Wish, to a: Wish) -> String {
        var out: [String] = []
        if b.people != a.people, !a.people.isEmpty { out.append(Self.joined(a.people.map(label))) }
        if b.how != a.how, let h = a.how { out.append(["calls": "mostly on calls", "visits": "face to face", "both": "calls and visits"][h] ?? h) }
        if b.wants != a.wants, let w = a.wants { out.append("about " + Self.joined(w.map { text(wants, $0) })) }
        if b.date != a.date, let d = a.date { out.append(text(d)) }
        if b.knows != a.knows, let k = a.knows { out.append(text(knows, k)) }
        if b.purpose != a.purpose, a.people.isEmpty, let p = a.purpose { out.append(text(purposes, p)) }
        return out.isEmpty ? "" : out.joined(separator: ", ").capitalisedFirst + "."
    }
}
