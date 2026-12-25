import Foundation

/// How well one item is held. `strength` goes from 1 (just met) to 7 (weeks apart and still there).
public struct Memory: Codable, Hashable, Sendable {
    public var strength = 0, misses = 0, times = 0
    /// Days, counted from 1970 in the learner's own time zone.
    public var due = 0, last: Int?, metOn: Int?
    /// Where the item stood when today began: one good evening can't do the work of several.
    public var from = 0
    /// Taken from the first conversation and not yet seen for real.
    public var guessed = false

    /// One answer. `floor` is how strong the answer alone shows it to be.
    mutating func take(_ a: Answer, floor: Int, today: Int, gaps: [Int] = Learner.gaps) {
        if last != today { from = strength; last = today }
        times += 1; guessed = false
        switch a {
        case .easy: strength = min(7, max(3, from + 1), max(strength + 1, floor))
        case .helped: strength = max(strength, min(2, floor))
        case .missed: strength = max(1, strength - (strength > 3 ? 2 : 1)); misses += 1
        }
        due = today + (a == .missed ? 1 : gaps[strength])
    }
}

public enum Answer: Int, Codable, Sendable { case missed, helped, easy }
public enum Pace: Int, Codable, Sendable { case slow = -1, steady, quick }

public struct Evening: Codable, Hashable, Sendable {
    public var day: Int, scene: String, good: Bool, fare: Int
    public var words: Int, phrases: Int, sentences: Int, new: [String], misses: Int
    public init(day: Int, scene: String, good: Bool, fare: Int = 0, words: Int = 0, phrases: Int = 0, sentences: Int = 0, new: [String] = [], misses: Int = 0) {
        self.day = day; self.scene = scene; self.good = good; self.fare = fare
        self.words = words; self.phrases = phrases; self.sentences = sentences; self.new = new; self.misses = misses
    }
}

/// What has happened so far in the scene being played.
public struct Tonight: Hashable, Sendable {
    public var scene: String, met: [String] = [], slipped: Set<String> = []
    public init(_ scene: String) { self.scene = scene }
}

/// Everything the app remembers about one person, and every decision that follows from it.
/// It is saved whole, and lessons added in an update never touch it.
public struct Learner: Codable, Sendable {
    public private(set) var memory: [String: Memory] = [:]
    /// The last twenty answers, oldest first.
    public private(set) var recent: [Answer] = []
    public private(set) var evenings: [Evening] = []
    public private(set) var played: [String] = []
    /// The scene that went badly last time, if any.
    public private(set) var toRepeat: String?
    /// 0 to 5, from the first conversation.
    public private(set) var start = 0
    public var showsRoman = true
    /// What this learner calls people: "mother", "father", "driver". Asked, never assumed; absent until asked.
    public private(set) var terms: [String: String] = [:]

    /// Days until an item returns, by strength.
    static let gaps = [0, 1, 1, 2, 4, 9, 21, 45]
    public init() {}

    enum Key: String, CodingKey { case memory, recent, evenings, played, toRepeat, start, showsRoman, terms }
    /// Anything missing from an older save gets its starting value.
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: Key.self)
        memory = try c.decodeIfPresent([String: Memory].self, forKey: .memory) ?? [:]
        recent = try c.decodeIfPresent([Answer].self, forKey: .recent) ?? []
        evenings = try c.decodeIfPresent([Evening].self, forKey: .evenings) ?? []
        played = try c.decodeIfPresent([String].self, forKey: .played) ?? []
        toRepeat = try c.decodeIfPresent(String.self, forKey: .toRepeat)
        start = try c.decodeIfPresent(Int.self, forKey: .start) ?? 0
        showsRoman = try c.decodeIfPresent(Bool.self, forKey: .showsRoman) ?? true
        terms = try c.decodeIfPresent([String: String].self, forKey: .terms) ?? [:]
    }
    public func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: Key.self)
        try c.encode(memory, forKey: .memory); try c.encode(recent, forKey: .recent); try c.encode(evenings, forKey: .evenings)
        try c.encode(played, forKey: .played); try c.encodeIfPresent(toRepeat, forKey: .toRepeat)
        try c.encode(start, forKey: .start); try c.encode(showsRoman, forKey: .showsRoman); try c.encode(terms, forKey: .terms)
    }

    public static func day(of date: Date = .now, in zone: TimeZone = .current) -> Int {
        Int(((date.timeIntervalSince1970 + Double(zone.secondsFromGMT(for: date))) / 86400).rounded(.down))
    }

    public var isNew: Bool { memory.isEmpty }
    public mutating func setTerm(_ key: String, _ value: String) { terms[key] = value }
    mutating func forgetTerm(_ key: String) { terms[key] = nil }
    public func strength(_ id: String) -> Int { memory[id]?.strength ?? 0 }

    // MARK: answers

    /// The learner answered. A first meeting counts as met, not as a question.
    public mutating func answer(_ item: Item, _ a: Answer, today: Int, tonight: inout Tonight, in c: Content = .shared) {
        if strength(item.id) == 0 {
            grade(item, .helped, floor: 1, asked: false, today: today, in: c)
            tonight.met.append(item.id)
        } else {
            grade(item, a, floor: a == .easy ? (strength(item.id) < 2 ? 2 : 3) : 2, asked: true, today: today, in: c)
            if a == .missed { tonight.slipped.insert(item.id) } else { tonight.slipped.remove(item.id) }
        }
    }

    /// A fare caught by ear, or not. The first one only shows how it goes.
    mutating func listened(_ right: Bool, first: Bool, today: Int, in c: Content) {
        guard let i = c.items.first(where: \.isListening) else { return }
        if first { grade(i, .helped, floor: 1, asked: false, today: today, in: c) } else { grade(i, right ? .easy : .missed, floor: right ? 2 : 0, asked: true, today: today, in: c) }
    }

    /// `floor` is how strong the answer alone shows the item to be.
    mutating func grade(_ item: Item, _ a: Answer, floor: Int, asked: Bool, today: Int, in c: Content) {
        var m = memory[item.id] ?? Memory(metOn: today)
        m.take(a, floor: floor, today: today)
        memory[item.id] = m
        if a == .easy { // saying the sentence was practice for its parts too
            for part in item.need where strength(part) > 0 { memory[part]!.due = max(memory[part]!.due, m.due) }
        }
        if asked { recent = Array((recent + [a]).suffix(20)) }
    }

    // MARK: pace

    /// Two misses in four slow it down until three go well. Three easy ones in a row speed it up, four or six after recent misses.
    public var pace: Pace { Self.pace(of: recent) }
    static func pace(of recent: [Answer]) -> Pace {
        var p = Pace.steady
        for i in recent.indices {
            func last(_ n: Int) -> ArraySlice<Answer>? { i + 1 >= n ? recent[(i + 1 - n)...i] : nil }
            let bad = recent[max(0, i - 11)...i].filter { $0 == .missed }.count
            let threeWell = last(3)?.allSatisfy { $0 != .missed } ?? false
            if recent[max(0, i - 3)...i].filter({ $0 == .missed }).count > 1, !(p == .slow && threeWell) { p = .slow }
            else if p == .slow ? threeWell : recent[i] == .missed { p = .steady }
            else if last(bad > 2 ? 6 : bad > 0 ? 4 : 3)?.allSatisfy({ $0 == .easy }) ?? false { p = .quick }
        }
        return p
    }

    /// How many whole sentences may be new in one evening.
    public var newSentences: Int {
        let bad = Double(recent.filter { $0 == .missed }.count) / Double(max(8, recent.count))
        return bad > 0.3 ? 0 : bad > 0.12 ? 1 : bad > 0 ? 3 : 9
    }

    /// May this item be met now? Its parts must hold, and only a few unsteady ones may be open at once.
    public func mayMeet(_ item: Item, tonight: Tonight?, in c: Content = .shared) -> Bool {
        if strength(item.id) > 0 { return true }
        let p = pace, met = tonight?.met ?? []
        let wanted = (item.level == .sentence ? 3 : item.level == .phrase ? 2 : 1) - (item.level != .word && p == .quick ? 1 : 0)
        guard item.need.allSatisfy({ c[$0]?.isListening == true || strength($0) >= wanted }) else { return false }
        let shaky = c.items.filter { !$0.isListening && strength($0.id) == 1 }.count
        guard shaky < (p == .slow ? 1 : p == .quick ? 5 : 3), met.count < (p == .slow ? 4 : p == .quick ? 11 : 6) else { return false }
        guard item.level == .sentence else { return true }
        return (p == .quick || (!evenings.isEmpty && p == .steady)) && met.filter { c[$0]?.level == .sentence }.count < newSentences
    }

    /// Which version of a line to ask for: the longest that holds, the next one up when it's time, a smaller one after a miss.
    public func pick(_ family: String, tonight: Tonight?, in c: Content = .shared) -> Item? {
        let all = c.items.filter { $0.family == family && !$0.isListening && (tonight == nil || $0.scene == tonight!.scene) }.sorted { $0.level < $1.level }
        let have = all.filter { strength($0.id) > 0 }, up = all.first { strength($0.id) == 0 }
        guard let top = have.last else { return up.flatMap { mayMeet($0, tonight: tonight, in: c) ? $0 : nil } }
        if tonight?.slipped.contains(top.id) == true, have.count > 1 { return have[have.count - 2] }
        if let up, up.level > top.level, strength(top.id) > 1, mayMeet(up, tonight: tonight, in: c), pace == .quick || tonight?.met.contains(top.id) != true { return up }
        return top
    }

    // MARK: evenings

    public mutating func finish(_ scene: String, good: Bool, fare: Int = 0, tonight: Tonight, misses: Int = 0, today: Int, in c: Content = .shared) {
        if !played.contains(scene) { played.append(scene) }
        toRepeat = good ? nil : scene
        evenings.append(Evening(day: today, scene: scene, good: good, fare: fare, words: owned(.word, in: c), phrases: owned(.phrase, in: c), sentences: owned(.sentence, in: c), new: tonight.met, misses: misses))
    }

    public enum Reason: String, Sendable { case first, again, holdFirst, invitedBack, change }
    /// Tonight's scene. Never the same one more than three evenings running.
    public func plan() -> (scene: String, reason: Reason) {
        guard played.contains("taxi"), let last = evenings.last else { return ("taxi", .first) }
        let lastThree = evenings.suffix(3), stuck = evenings.count > 2 && lastThree.allSatisfy { $0.scene == last.scene }
        if toRepeat == "taxi", !stuck { return ("taxi", .again) }
        func shaky(_ k: String, _ basics: [String]) -> Bool {
            last.scene == k && lastThree.filter { $0.scene == k }.count < 3 && basics.filter { strength($0) > 2 }.count < 2
        }
        if shaky("taxi", ["kati", "mahango", "five"]) { return ("taxi", .holdFirst) }
        if !played.contains("dinner") { return ("dinner", .first) }
        if shaky("dinner", ["aama", "mitho", "pugyo"]) { return ("dinner", .holdFirst) }
        if toRepeat == "dinner", !stuck { return ("dinner", .invitedBack) }
        return (last.scene == "taxi" ? "dinner" : "taxi", .change)
    }

    /// The first conversation is only a starting guess, which the scenes then check.
    public mutating func begin(at level: Int, today: Int, in c: Content = .shared) {
        start = level; showsRoman = level < 4
        guard isNew, level > 1 else { return }
        for i in c.items where !i.isListening && i.level.rawValue < (level > 3 ? 2 : 1) { memory[i.id] = Memory(strength: 2, due: today, guessed: true) }
    }

    // MARK: what to show

    public func owned(_ level: Item.Level, in c: Content = .shared) -> Int {
        c.items.filter { $0.level == level && !$0.isListening && strength($0.id) > 1 && memory[$0.id]?.guessed != true }.count
    }
    /// Met, but not holding yet.
    public func open(in c: Content = .shared) -> Int { c.items.filter { !$0.isListening && strength($0.id) == 1 }.count }

    func isDue(_ id: String, _ today: Int) -> Bool { memory[id].map { $0.strength > 0 && !$0.guessed && $0.due <= today } ?? false }
    /// What is fading today. A part isn't listed when the line it belongs to is.
    public func due(today: Int, in c: Content = .shared) -> [Item] {
        c.items.filter { i in !i.isListening && isDue(i.id, today) && !c.items.contains { $0.need.contains(i.id) && isDue($0.id, today) } }
    }
    public func nextDue(after today: Int) -> Int { max(today + 1, min(today + 9, memory.values.map(\.due).filter { $0 > today }.min() ?? .max)) }

    /// Two phones, one person: keep whichever copy of each item was used last.
    public func merged(with other: Learner) -> Learner {
        let newer = (evenings.last?.day ?? 0, evenings.count) >= (other.evenings.last?.day ?? 0, other.evenings.count) ? self : other
        var out = newer
        for (id, m) in (newer.evenings == evenings ? other : self).memory {
            if let mine = out.memory[id], (mine.last ?? 0, mine.times) >= (m.last ?? 0, m.times) { continue }
            out.memory[id] = m
        }
        for s in played + other.played where !out.played.contains(s) { out.played.append(s) }
        for (k, v) in (newer.evenings == evenings ? other : self).terms where out.terms[k] == nil { out.terms[k] = v }
        return out
    }
}
