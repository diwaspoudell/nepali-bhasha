import Foundation

/// One thing that happened in a scene. Never a quiz, and never the learner's own opinion of themselves.
public enum Happened: String, Codable, Sendable, CaseIterable {
    /// The right line at the first go, with nothing whispered.
    case alone
    /// Right without a whisper, but not at once.
    case second
    /// Said after someone whispered it.
    case helped
    /// Put together silently: they know it, but nobody has heard it yet.
    case built
    /// Knew what they wanted to answer, in English.
    case meant
    /// Couldn't follow, or answered something else.
    case lost
    /// Another line than one that fits.
    case slip
    /// Nothing was said, or nobody could tell what. Neither says anything about anyone.
    case silent, unsure
    /// Someone else said it, so that it could go on.
    case passed
}

/// Where a learner stands, line by line, and which scene that makes the next one. It's design/scenes/stage.js in Swift: same rules, same order, same numbers,
/// and StageTests plays the same learners through both. The reasons are in design/scenes/README.md. It counts scenes and never days.
public struct Standing: Codable, Equatable, Sendable {
    public struct Held: Codable, Equatable, Sendable {
        var heard = 0, lost = 0
        /// 0 never, 1 with help, 2 alone.
        var said = 0
        /// The scenes it worked in alone.
        var places: [String] = []
        /// `quiet`: only ever put together silently.
        var slips = 0, last = -9, gap = 1, quiet = false
        /// The scene it was last whispered in, by number.
        var whispered: Int?
        public init() {}
        public init(from d: Decoder) throws {
            let c = try d.container(keyedBy: CodingKeys.self); func n(_ k: CodingKeys, _ v: Int) throws -> Int { try c.decodeIfPresent(Int.self, forKey: k) ?? v }
            heard = try n(.heard, 0); lost = try n(.lost, 0); said = try n(.said, 0); places = try c.decodeIfPresent([String].self, forKey: .places) ?? []
            slips = try n(.slips, 0); last = try n(.last, -9); gap = try n(.gap, 1); quiet = try c.decodeIfPresent(Bool.self, forKey: .quiet) ?? false; whispered = try c.decodeIfPresent(Int.self, forKey: .whispered)
        }
        /// 0 new, 1 follows it, 2 says it with help, 3 alone, 4 alone in a scene it wasn't met in.
        var at: Int { said == 2 ? (places.count > 1 ? 4 : 3) : said > 0 ? 2 : heard > lost ? 1 : 0 }
    }
    public private(set) var lines: [String: Held] = [:]
    /// Scenes played so far, the first visit included, and which ones.
    public private(set) var n = 0, seen: [String] = []
    public var speed = Speed.steady
    public init() {}
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        lines = try c.decodeIfPresent([String: Held].self, forKey: .lines) ?? [:]; n = try c.decodeIfPresent(Int.self, forKey: .n) ?? 0
        seen = try c.decodeIfPresent([String].self, forKey: .seen) ?? []; speed = (try? c.decodeIfPresent(Speed.self, forKey: .speed)) ?? .steady
    }

    public mutating func note(_ line: String, _ what: Happened, in scene: String) {
        var x = lines[line] ?? Held(), what = what
        if what == .alone, x.whispered == n { what = .second } // it was whispered a moment ago
        if what == .helped { x.whispered = n }
        switch what {
        case .alone:
            x.heard += 1; x.said = 2; if !x.places.contains(scene) { x.places.append(scene) }
            x.gap = min(16, x.last < 0 ? 1 : x.gap * 2); x.slips = 0; x.quiet = false; x.last = n
        case .second: x.heard += 1; x.said = max(1, x.said); x.gap = 1; x.quiet = false; x.last = n
        case .helped: x.said = max(1, x.said); x.gap = 1; x.quiet = false; x.last = n
        case .built: x.heard += 1; if x.said == 0 { x.quiet = true }; x.said = max(1, x.said); x.gap = 1; x.last = n
        case .meant: x.heard += 1
        case .lost: x.lost += 1
        case .slip: x.gap = 1; x.slips += 1; if x.slips > 1, x.said == 2 { x.said = 1; x.slips = 0 } // once is nothing, twice brings the help back
        case .silent, .unsure, .passed: break
        }
        lines[line] = x
    }
    /// A scene is over. The first visit counts as one, but isn't kept as one to come back to.
    public mutating func finish(_ scene: String, isFirst: Bool = false) { if !isFirst { seen.append(scene) }; n += 1 }

    // MARK: where they stand

    public func at(_ line: String) -> Int { lines[line]?.at ?? 0 }
    /// An ability is only as far along as the line of it that's furthest behind.
    public func level(_ a: Ability) -> Int { a.lines.map { $0.map(at).max() ?? 0 }.min() ?? 0 }
    public func level(_ id: String, _ c: Situations = .shared) -> Int { level(c.ability(id)) }
    /// Nobody has heard any of it yet.
    public func isQuiet(_ a: Ability) -> Bool { let l = a.lines.joined().compactMap { lines[$0] }.filter { $0.said > 0 }; return !l.isEmpty && l.allSatisfy(\.quiet) }
    /// It worked, and by now it's time to need it again.
    func isOld(_ line: String) -> Bool { guard let x = lines[line], x.at > 1 else { return false }; return n - x.last > x.gap }
    public func isFading(_ a: Ability) -> Bool { a.lines.joined().contains(where: isOld) }

    public enum Help: String, Sendable { case whisper, cue, none }
    /// What's there from the start of a turn. A line that nobody has given them yet is always whispered.
    public func help(_ line: String) -> Help { let l = at(line); return l < 2 ? .whisper : l == 2 || isOld(line) ? .cue : .none }
    /// The help for a turn: by the line of it that they have met, or its first.
    public func help(_ t: Situation.Turn) -> Help { help(t.say.first { lines[$0] != nil } ?? t.say[0]) }

    /// Everything that's new in a scene, counted in lines.
    func fresh(_ s: Situation) -> Int { Set(s.turns.filter { ($0.say.map(at).max() ?? 0) < 2 }.map { $0.say[0] }).count }
    /// How much someone follows, and how much they say, on a scale of one to three. The two decide different things.
    func ears(_ c: Situations) -> Int { let n = c.can.count { level($0) > 0 }; return n < 2 ? 1 : n < 5 ? 2 : 3 }
    func mouth(_ c: Situations) -> Int { let n = c.can.count { level($0) > 2 }; return n < 2 ? 1 : n < 4 ? 2 : 3 }

    // MARK: what comes next

    /// One scene that's allowed now, and why.
    public struct Offer: Equatable, Sendable, Identifiable {
        public enum Reason: String, Sendable { case mute, new, move, old, again }
        /// `isOver`: more new lines than their speed asks for, because nothing smaller is left.
        public var id: String, fresh: Int, isOver: Bool, reason: Reason, about: [String]
    }
    /// The scenes this learner may play now, the best one first. Never the same one twice in a row, and never none.
    public func next(_ c: Situations = .shared) -> [Offer] {
        struct Look { var s: Situation, n: Int, open: [String], mute: [String], move: [String], old: [String], ids: [String], isReady: Bool, score: Double, isOver = false }
        let most = c.speed[speed.rawValue] ?? 3, last = seen.last, ears = ears(c), mouth = mouth(c)
        let all = c.list.map { s -> Look in
            let ids = c.abilities(s), open = ids.filter { level($0, c) < 2 }, mute = ids.filter { level($0, c) == 1 }, old = ids.filter { isFading(c.ability($0)) }, n = fresh(s)
            let move = ids.filter { id in level(id, c) == 3 && !c.ability(id).lines.joined().contains { lines[$0]?.places.contains(s.id) == true } }
            let isReady = open.allSatisfy { c.ability($0).needs.allSatisfy { level($0, c) > 0 || ids.contains($0) } }
            var score = Double((n > 0 && n <= most ? 2 + n : n > 0 ? 0 : -1) + mute.count + move.count + old.count - abs(s.listen - ears))
            score -= 1.6 * Double(abs(s.lead - mouth)); score -= Double(3 * seen.count { $0 == s.id }); score -= s.like == (last ?? c.first.id) ? 4 : 0; score -= Double(s.order) * 0.01
            return Look(s: s, n: n, open: open, mute: mute, move: move, old: old, ids: ids, isReady: isReady, score: score)
        }
        func smallest(_ x: [Look]) -> [Look] { Array(x.enumerated().sorted { ($0.element.n, $0.offset) < ($1.element.n, $1.offset) }.prefix(1).map(\.element)) }
        var list = all.filter { $0.isReady && $0.n <= most }
        // all that fits is known: the smallest step above it, so that a slower speed never shuts anything away
        if !list.contains(where: { $0.n > 0 }) { list += smallest(all.filter { $0.isReady && $0.n > most && $0.s.id != last }).map { var x = $0; x.isOver = true; x.score += 6; return x } }
        // nobody ever runs into a wall
        if !list.contains(where: { $0.s.id != last }) { let o = all.filter { $0.isReady && $0.s.id != last }; list = o.isEmpty ? all.filter(\.isReady) : smallest(o) }
        return list.enumerated().sorted { a, b in
            let x = a.element, y = b.element; if (x.s.id == last) != (y.s.id == last) { return y.s.id == last }
            return x.score != y.score ? x.score > y.score : a.offset < b.offset
        }.map { let x = $0.element, r: (Offer.Reason, [String]) = !x.mute.isEmpty ? (.mute, x.mute) : !x.open.isEmpty ? (.new, x.open) : !x.move.isEmpty ? (.move, x.move) : !x.old.isEmpty ? (.old, x.old) : (.again, x.ids)
            return Offer(id: x.s.id, fresh: x.n, isOver: x.isOver, reason: r.0, about: r.1) }
    }
    /// The question a scene ends on: never one they have already answered, as long as there's another.
    public func question(_ s: Situation) -> String? { s.open.first { at(Situations.answers[$0] ?? "") < 2 } ?? s.open.last }
    /// They follow this question already, and only haven't answered it yet.
    public func follows(question q: String) -> Bool { at(Situations.answers[q] ?? "") > 0 }

    // MARK: the first visit

    /// What kind of start this was. It picks a sentence on the screen and never a scene.
    public enum Kind: String, Sendable { case unheard, quiet, start, quick, listener, some }
    public func kind(_ c: Situations = .shared) -> Kind {
        let a = c.first.turns.map { c.ability(c.home($0.say[0])) }, f = a.count { level($0) > 0 }, s = a.count { level($0) > 2 }
        if lines.values.allSatisfy({ $0.heard == 0 && $0.said == 0 && $0.lost == 0 }) { return .unheard }
        return a.contains(where: isQuiet) ? .quiet : f < 2 ? .start : s >= 4 ? .quick : f - s > 1 ? .listener : .some
    }
}

/// The first visit gets harder until it's clear where someone stands. Following and speaking are watched apart.
public struct Climb: Equatable, Sendable {
    public private(set) var lost = 0, mute = 0, still = 0
    public init() {}
    public struct Step: Equatable, Sendable { public var stop: Bool, listenOnly: Bool, ask: Bool }
    /// `stop`: two in a row they couldn't follow. `listenOnly`: two they didn't say, so from here on it only asks what was meant. `ask`: would they rather answer without talking?
    @discardableResult public mutating func step(_ w: Happened) -> Step {
        still = w == .silent ? still + 1 : 0
        if w == .lost { lost += 1 } else if [.alone, .second, .built, .meant, .helped].contains(w) { lost = 0 }
        if [.alone, .second, .built].contains(w) { mute = 0 } else if w != .silent, w != .unsure { mute += 1 }
        return Step(stop: lost > 1, listenOnly: mute > 1, ask: still > 1)
    }
    /// They couldn't follow, and then said it with help: that's one more they didn't say, and it doesn't make up for not following.
    public mutating func unsaid() { mute += 1 }
}
