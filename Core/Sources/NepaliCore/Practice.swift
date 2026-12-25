import Foundation

/// What the phone heard this learner say in the family course: which lines come through and which keep being missed.
/// It counts sittings, not days: the next call can be taken at any moment. Only someone who comes back after a break is asked how long it's been.
public struct Practice: Codable, Equatable, Sendable {
    public struct Held: Codable, Equatable, Sendable {
        /// Its `due`, `last` and `metOn` are sittings here.
        public var memory = Memory()
        /// Misses in a row, and the sittings in a row that had one.
        public var slips = 0, bad = 0
        /// Times asked for in the last sitting it was asked for.
        public var asks = 0
        var lastMiss: Int?
        /// Missed in three sittings running. It may be the ear and not the learner, so it rests, comes back now and then, and holds nothing up.
        public var isAside: Bool { bad > 2 }
    }
    public private(set) var lines: [String: Held] = [:]
    /// The last twenty answers, oldest first.
    public private(set) var recent: [Answer] = []
    /// The sittings each call was taken in, first with help and then without.
    public private(set) var called: [Int: [Int]] = [:], tried: [Int: [Int]] = [:]
    /// Which sitting this is, and how many days went by before it.
    public private(set) var sitting = 0, away = 0
    private var lastDay: Int?
    /// What they wanted to say in real life and couldn't, in their own English.
    public var wished = ""
    public init() {}
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        lines = try c.decodeIfPresent([String: Held].self, forKey: .lines) ?? [:]; recent = try c.decodeIfPresent([Answer].self, forKey: .recent) ?? []
        called = try c.decodeIfPresent([Int: [Int]].self, forKey: .called) ?? [:]; tried = try c.decodeIfPresent([Int: [Int]].self, forKey: .tried) ?? [:]
        sitting = try c.decodeIfPresent(Int.self, forKey: .sitting) ?? 0; away = try c.decodeIfPresent(Int.self, forKey: .away) ?? 0
        lastDay = try c.decodeIfPresent(Int.self, forKey: .lastDay); wished = try c.decodeIfPresent(String.self, forKey: .wished) ?? ""
    }

    /// Sittings until a line returns, by strength.
    static let gaps = [0, 1, 1, 2, 4, 8, 16, 32]
    /// Asked for more often than this in one sitting, a line only annoys.
    public static let asks = 4

    /// Someone is about to go on. Opening the app and closing it again doesn't count.
    public mutating func begin(day: Int = Learner.day()) {
        let isUsed = sitting == 0 || lines.values.contains { $0.memory.last == sitting } || called.values.joined().contains(sitting) || tried.values.joined().contains(sitting)
        if isUsed { sitting += 1; away = 0 }
        away = max(away, lastDay.map { day - $0 } ?? 0); lastDay = day
    }
    /// The app listened for a line. Silence, a noisy room and "it may have been another line" say nothing about the learner, so they don't count against anyone.
    public mutating func heard(_ h: Ear.Heard, wanted id: String, helped: Bool = false) {
        var x = lines[id] ?? Held(memory: Memory(metOn: sitting)); let isNew = x.memory.strength == 0
        if x.memory.last != sitting { x.asks = 0; x.memory.from = x.memory.strength; if !isNew { x.memory.last = sitting } }
        x.asks += 1
        let a: Answer
        switch h {
        case .right: a = helped || isNew ? .helped : .easy
        case .other(_, clearly: true): a = .missed
        case .other, .nothing: if !isNew { lines[id] = x }; return
        }
        x.memory.take(a, floor: isNew ? 1 : a == .easy ? (x.memory.strength < 2 ? 2 : 3) : 2, today: sitting, gaps: Self.gaps)
        if a == .missed { if x.lastMiss != sitting { x.bad += 1; x.lastMiss = sitting }; x.slips += 1 } else { x.slips = 0; x.bad = 0 }
        if x.isAside { x.memory.due = sitting + 4 }
        lines[id] = x
        // one hard line, asked for again and again, mustn't make the whole course look too hard
        if (!isNew && x.slips < 3) || (isNew && a == .missed) { recent = Array((recent + [a]).suffix(20)) }
    }
    /// A whole call was taken.
    public mutating func took(_ unit: Int, helped: Bool) { if helped { called[unit, default: []].append(sitting) } else { tried[unit, default: []].append(sitting) } }

    public var pace: Pace { Learner.pace(of: recent) }
    public func strength(_ id: String) -> Int { lines[id]?.memory.strength ?? 0 }
    /// Said right without help, and not lost since.
    public var comesThrough: [String] { lines.filter { $0.value.memory.strength > 1 && $0.value.slips == 0 }.keys.sorted() }
    /// Missed at least twice in a row, the worst first.
    public var keepsMissing: [String] { lines.filter { $0.value.slips > 1 && !$0.value.isAside }.sorted { (-$0.value.slips, $0.key) < (-$1.value.slips, $1.key) }.map(\.key) }
    /// Lines that rest for a while.
    public var aside: [String] { lines.filter(\.value.isAside).keys.sorted() }
    /// The last sitting that brought a new line or a call.
    var lastFresh: Int? { [lines.values.compactMap(\.memory.metOn), called.values.flatMap { $0 }, tried.values.flatMap { $0 }].joined().max() }
    func mayAsk(_ id: String) -> Bool { lines[id].map { $0.memory.last != sitting || $0.asks < Self.asks } ?? true }
}

public extension Course {
    /// Everything this learner may have learned to say by now, to tell a line from. Lines that hold a word nobody has asked for yet stay out.
    func lines(upTo unit: Int, _ w: Callword?) -> [String] {
        units.filter { $0.n <= unit }.flatMap { u in u.say.filter { $0.kind != "term" }.map { u.greeting($0, w) } }.filter { !$0.ne.replacing(#"\{elder\}"#, "").contains("{") }.map { $0.spoken(w).ne }
    }
}

/// What this learner could do next. The rules of the course decide what is allowed, and Apple's model picks among that, because it can read
/// the learner's own words about what they want. It sees English only, gives back the name of a step and nothing else, and whatever it says is looked up here.
public struct Plan: Equatable, Sendable {
    public struct Step: Equatable, Sendable, Identifiable {
        public enum Kind: String, Sendable { case mend, new, call, cold, unit, sample }
        public enum Why: String, Sendable { case missed, shaky, goesOn, wanted, inOrder, away }
        public var kind: Kind, unit: Int, lines: [String], why: Why
        /// It moves a call forward that was planned for later. The learner is asked first.
        public var isChange = false
        public var id: String { kind == .mend || kind == .sample ? kind.rawValue : "\(kind.rawValue)-\(unit)" }
    }
    /// Lines to open with: they are fading, or were missed.
    public var warmUp: [String]
    /// What may come next, the course's own choice first. Never empty.
    public var steps: [Step]

    public init(_ f: Family, date: Date = .now, in c: Course = .shared) {
        let p = f.practice, order = f.wish.path(today: date, in: c).units
        // a call that didn't work three times lets the next one open, and its lines come along
        let open = order.filter { !f.passed.contains($0) && (p.tried[$0]?.count ?? 0) < 3 }
        let unit = open.first ?? order.last!, ids = Set(c.units.flatMap(\.say).filter { $0.kind != "term" }.compactMap(\.id))
        let known = p.lines.filter { ids.contains($0.key) && $0.value.memory.strength > 0 && p.mayAsk($0.key) }
        let due = known.filter { $0.value.memory.due <= p.sitting || ($0.value.slips > 0 && !$0.value.isAside) }.sorted { (-$0.value.slips, $0.value.memory.due, $0.key) < (-$1.value.slips, $1.value.memory.due, $1.key) }.map(\.key)
        let missing = p.keepsMissing.filter { known[$0] != nil }
        let shaky = known.filter { !$0.value.isAside && !missing.contains($0.key) }.sorted { ($0.value.memory.strength, $0.key) < ($1.value.memory.strength, $1.key) }.map(\.key)
        // after a break everything has faded, whatever the count says
        warmUp = Array((p.away < 7 ? due : due + shaky.filter { !due.contains($0) }).prefix(c.recall))
        // what is missed, with one or two that do work beside it
        let mend = Step(kind: .mend, unit: unit, lines: Array((missing + shaky).prefix(c.recall)), why: missing.isEmpty ? .shaky : .missed), isSlow = p.pace == .slow
        let isStale = p.lastFresh.map { p.sitting - $0 > 2 } ?? false // two sittings of the same is enough for anyone
        if p.away > 30 { // two lines of each call they finished show what is left
            let some = c.units.filter { f.passed.contains($0.n) }.flatMap { u in u.say.compactMap(\.id).filter { known[$0] != nil }.prefix(2) }
            steps = [Step(kind: .sample, unit: unit, lines: some.isEmpty ? Array(known.keys.sorted().prefix(4)) : some, why: .away)]; return
        }
        if p.away >= 7, let easy = f.passed.last ?? p.called.keys.sorted().last { steps = [Step(kind: .call, unit: easy, lines: [], why: .away)]; return }
        if missing.count > 2, !isStale { steps = [mend]; return }

        // the call they are in, one step further
        let u = c[unit], left = u.deal(first: c.first).joined().compactMap(\.id).filter { p.strength($0) == 0 }, begun = left.count < u.say.count { $0.kind != "term" }
        var next: [Step] = []
        if !left.isEmpty {
            let isQuick = p.pace == .quick && !p.lines.contains { $0.value.slips > 0 }
            next = [Step(kind: .new, unit: unit, lines: Array(left.prefix(isSlow ? 2 : isQuick ? 5 : c.first)), why: .goesOn)]
        } else { // with help, once more with something changed, and then without help
            next = [Step(kind: (p.called[unit]?.count ?? 0) > 1 ? .cold : .call, unit: unit, lines: [], why: .goesOn)]
        }
        // between two calls the order may change, but the first four stay first and the last stays last
        if !begun, unit > 4, let new = next.first {
            let topics = Set((f.wish.wants ?? []).compactMap { c.topics[$0] })
            next = open.filter { $0 != 12 || open.count == 1 }.prefix(3).enumerated().map { i, n in
                Step(kind: .unit, unit: n, lines: Array(c[n].deal(first: c.first).joined().compactMap(\.id).prefix(new.lines.count)), why: topics.contains(n) ? .wanted : .inOrder, isChange: i > 0)
            }
        }
        if !missing.isEmpty || (isSlow && !shaky.isEmpty) { next = (isSlow || missing.count > 2) && !isStale ? [mend] + next : next + [mend] }
        steps = next
    }

    /// The step the model named, if it is one of these. Anything else gets the course's own choice.
    public func step(named id: String?) -> Step { steps.first { $0.id == id } ?? steps[0] }

    /// Everything the model is told. English only, so that it never has Nepali to copy or change.
    public func brief(_ f: Family, in c: Course = .shared) -> String {
        func names(_ a: [String]) -> String { a.compactMap { i in c.units.lazy.flatMap(\.say).first { $0.id == i }.map { "“\($0.en.gloss)”" } }.joined(separator: ", ") }
        func list(_ a: [String]) -> String { a.isEmpty ? "nothing yet" : names(a) }
        let w = f.wish, p = f.practice, pace = [Pace.slow: "finding it hard", .steady: "steady", .quick: "finding it easy"][p.pace]!
        let talk = w.people.isEmpty ? "their family" : Course.joined(w.people.map(c.label)), about = w.wants.map { Course.joined($0.map { c.text(c.wants, $0) }) } ?? "everyday family talk"
        var a = ["They want to talk with \(talk) about \(about)."]
        if !w.words.isEmpty { a.append("In their words: “\(w.words)”") }
        if !p.wished.isEmpty { a.append("Lately they wanted to say, and couldn't: “\(p.wished.prefix(200))”") }
        a += ["They can say: \(list(Array(p.comesThrough.suffix(12)))).", "They keep missing: \(list(p.keepsMissing)).", "Right now they are \(pace).", "Steps:"]
        a += steps.map { s in
            switch s.kind {
            case .mend: "\(s.id): practise \(names(s.lines)) again, before anything new"
            case .new: "\(s.id): learn \(names(s.lines)), for the call “\(c[s.unit].title)”"
            case .call: "\(s.id): take the call “\(c[s.unit].title)”, with help"
            case .cold: "\(s.id): take the call “\(c[s.unit].title)” without help"
            case .unit: "\(s.id): start the call “\(c[s.unit].title)”. \(c[s.unit].can)"
            case .sample: "\(s.id): see what is still there"
            }
        }
        return a.joined(separator: "\n")
    }
    /// Why this comes next, for the learner. Written here and not by the model.
    public func reason(_ s: Step, _ f: Family, in c: Course = .shared) -> String {
        let l = s.lines.first.flatMap { i in c.units.lazy.flatMap(\.say).first { $0.id == i }?.en.gloss }
        switch s.why {
        case .missed: return l.map { "“\($0.capitalisedFirst)” isn't coming through yet, so that first." } ?? "What isn't coming through yet, first."
        case .shaky: return "A little more of what you have, before anything new."
        case .away: return "It's been a while, so we start with something you know."
        case .wanted: return c.topics.first { $0.value == s.unit }.map { "You asked for \(c.text(c.wants, $0.key))." } ?? "You asked for this."
        case .goesOn: return s.kind == .cold ? "You've taken this call with help. Now without." : "Next in “\(c[s.unit].title)”"
        case .inOrder: return s.isChange ? "This may fit better what you told me. Shall we do it first?" : "Next in your order."
        }
    }
}
