import Foundation

/// The model on the phone, as the talk sees it.
public protocol Mind: Sendable {
    /// Something to read by itself, something written back.
    func write(_ r: Request, seed: Int) async throws -> String
    /// Reads what stays the same for a whole talk, and keeps it ready.
    func load(_ r: Request) async throws
    /// The learner's next line in that talk. Gives everything written so far, again and again as it grows. `again`: the last answer doesn't count, as if it had never been asked for.
    func say(_ text: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error>
    /// Whether the talk that was read is still there. It isn't when the phone wanted the room back in between.
    func isLoaded() async -> Bool
}
extension Mind { public func isLoaded() async -> Bool { true } }

/// Where a talk happens, and with whom. It's a place and something to find out, not a list of turns.
public struct Place: Decodable, Sendable, Equatable, Identifiable {
    public var id: String, person: String, title: String, where_: String
    /// What the learner could try for, in English. They may talk about anything else.
    public var goal: String, picture: String
    /// What the person says first when the model has nothing to begin with.
    public var opens: [Line]
    private enum CodingKeys: String, CodingKey { case id, person, title, where_ = "where", goal, picture, opens }
}

/// What's kept of one turn, so that it can be judged afterwards: only text, and nothing that says who the learner is.
public struct Record: Codable, Sendable, Equatable {
    /// Signs that a turn went wrong, seen without anybody judging it.
    public enum Sign: String, Codable, Sendable { case repeated, didntUnderstand = "didnt_understand", silent, thatsOff = "thats_off" }
    public var heard: String, means: String, plan: String, reply: String, ms: Int, tries: Int, check: [String], signs: [Sign]
    /// What the teacher asked for in this turn, if anything.
    public var aim: String?
    /// How long after the learner's words were there the first sentence was written, and after how long it could be heard, both in thousandths of a second. And how long the pause was before that, in which nothing could begin.
    public var first: Int?, sound: Int?, pause: Int?
}

/// A talk that nobody wrote beforehand. The person answers what was just said, remembers the talk and follows it anywhere.
@MainActor public final class FreeTalk {
    public struct Reply: Sendable, Equatable { public var line: Line, faults: [Fault] }
    public let place: Place
    /// Empty, or "beginner": then they keep to short, easy sentences.
    public var level: String
    public private(set) var turns: [TalkTurn] = [], records: [Record] = []
    private let mind: any Mind, rules: TalkRules
    /// What the family knows. The app keeps it between talks.
    public private(set) var home: Household
    /// The hint from the teacher, whom the learner never sees, for the answer to the last line.
    public private(set) var aim = ""
    /// The last answer was broken off, so the model has to forget it.
    private var isLoose = false
    /// The first turn the model has before it. A long talk gets too long for it, so then it reads the newest ones afresh.
    private var from = 0; static let most = 24, stays = 9
    private let now: @Sendable () -> Date, calendar: Calendar

    public init(_ place: Place, level: String = "", home: Household = Household(), mind: any Mind, rules: TalkRules = .shared, calendar: Calendar = .current, now: @escaping @Sendable () -> Date = { Date() }) { self.place = place; self.level = level; self.home = home; self.mind = mind; self.rules = rules; self.calendar = calendar; self.now = now }

    /// What the family knows by now, before the talk begins.
    public func remind(_ h: Household) { if turns.isEmpty { home = h } }
    /// They speak first, with a line that's already there.
    public func open(_ line: Line) { turns.append(TalkTurn(reply: line.ne, means: "", english: line.en)) }
    /// They speak at once, with what was thought of before. Nil when there is nothing. The model still has to read the talk: `settle` before the first answer.
    public func beginAtOnce() -> Line? {
        guard turns.isEmpty, let l = home.opening(place.person, level, now(), calendar) else { return nil }; home.opened(place.person); open(l); return l
    }
    public func settle() async throws { try await load() }
    /// Thinks of what they'll open with next time, and changes nothing else. For when nobody is waiting.
    public func thinkAhead() async throws -> Household {
        guard turns.isEmpty, home.opening(place.person, level, now(), calendar) == nil else { return home }
        let l = try await begin(); home.getReady(place.person, l, level, now(), calendar); turns = []; return home
    }
    /// They speak first, with something of their day or of the last talk. Falls back on a line of the place.
    public func begin() async throws -> Line {
        let who = place.person; if turns.contains(where: \.isLearner), let l = turns.last(where: { !$0.isLearner }) { try await load(); return Line(ne: l.text, ro: Sounds.latin(l.text), en: l.english ?? "") } // it broke off: go on where it was
        turns = []
        if let r = home.dayRequest(who, now(), rules, calendar) { let t = try await mind.write(r, seed: Int(now().timeIntervalSince1970 / 86400) + who.count); home.keepDay(who, t, now(), calendar) }
        try await load(); if let l = try await opener() { return l }; let l = place.opens.randomElement()!; open(l); try await load(); return l
    }
    /// The first line has time: nobody waits for an answer yet. Each try is read back into English, and what comes back differently, or odd, isn't said.
    private func opener() async throws -> Line? {
        var asked = TalkTurn(learner: rules.file.enter), best: (line: Line, means: String, score: Double, at: Int)?, last = 0; asked.note = rules.note([asked], recall: home.recall(place.person, now(), [asked], rules, calendar))
        for i in 0..<3 where (best?.score ?? -1) < 0.4 {
            var text = ""; let again = isLoose; isLoose = true; last = i
            for try await t in mind.say(asked.text + (asked.note ?? "") + (i > 0 ? " (Something else.)" : ""), most: 60, again: again) { text = t }
            let r = rules.read(text); guard !r.nepali.isEmpty else { continue }
            let bad = rules.faults(r.nepali, after: [], says: rules.people[place.person]!.says, english: r.english).map(\.weight).reduce(0, +), score = rules.closeness(r.english, try await mind.write(rules.backwards(r.nepali), seed: 1)) - 0.3 * Double(bad)
            if score > best?.score ?? -9 { best = (Line(ne: r.nepali, ro: Sounds.latin(r.nepali), en: r.english), r.means, score, i) }
        }
        guard let b = best, b.score > 0 else { return nil }
        open(b.line); if b.at == last { isLoose = false } else { try await load() } // the model has to know which of them was said
        return b.line
    }
    /// The talk is over. It's owed to their memory until `remember` has gone through it, also when the app is closed in between.
    public func close() -> Household { if turns.contains(where: \.isLearner) { home.owe(place.person, turns, now()) }; return home }
    /// After the talk: what stays with this person, and what they'd tell at home.
    public func remember() async throws -> Household {
        while let o = home.owed.first {
            var h = home; let told = h.keep(o.who, try await mind.write(h.rememberRequest(o.who, o.turns, rules), seed: 3), o.at, rules, calendar)
            if h.hush(o.who, o.turns, o.at, rules, calendar) { h.paid(); home = h; continue } // what they asked to keep quiet stays with this person
            let free = h.openToAll(o.who, told, rules)
            if !free.isEmpty { h.pass(o.who, free, try await mind.write(Household.passRequest(o.who, free, rules), seed: 3), o.at, calendar) }
            h.paid(); home = h
        }
        return home
    }

    private func load() async throws { isLoose = false; try await mind.load(rules.loaded(place.person, Array(turns[from...]), level: level, head: home.head(place.person, now(), rules, calendar))) }
    /// After a reply, while they still speak: a talk that got long is read again from its newest turns.
    public func tidy() async throws { guard turns.count - from > Self.most else { return }; from = turns.count - Self.stays; if turns[from].isLearner { from += 1 }; try await load() }

    /// What they say back. Written once, and `first` gets the first sentence as soon as it's there and nothing is wrong with it. Only a heavy fault has it written again.
    public func answer(_ heard: String, first: (Line) -> Void = { _ in }) async throws -> Reply {
        do { if await !mind.isLoaded() { try await load() }; return try await once(heard, first: first) }
        catch let e where e is CancellationError || e is Trouble { throw e }
        catch { try Task.checkCancellation(); try await load(); return try await once(heard, first: first) } // the model broke off or was let go: read it all again, once
    }
    private func once(_ heard: String, first: (Line) -> Void) async throws -> Reply {
        let clock = ContinuousClock(), start = clock.now, before = turns, who = place.person, says = rules.people[who]!.says; var asked = TalkTurn(learner: heard)
        aim = rules.hint(before + [asked]); asked.note = rules.note(before + [asked], aim: aim, recall: home.recall(who, now(), before + [asked], rules, calendar)); turns.append(asked)
        let weight = { (f: [Fault]) in f.map(\.weight).reduce(0, +) }, passed = { Int((clock.now - start) / .milliseconds(1)) }, old = rules.isLost(heard) ? [] : before
        do {
            var best: (means: String, english: String, nepali: String, faults: [Fault])?, spoken: String?, at: Int?, tries = 0
            for i in 0..<2 where spoken == nil && (best.map { weight($0.faults) >= 3 } ?? true) {
                var text = ""; tries += 1; let again = isLoose; isLoose = true
                for try await t in mind.say(heard + (asked.note ?? "") + (i > 0 ? hint(best?.faults ?? []) : ""), most: 130, again: again) {
                    text = t; var r = rules.read(t); r.nepali = rules.straight(r.nepali, after: heard); guard spoken == nil, let s = TalkRules.first(of: r.nepali, isWhole: false) else { continue }
                    let f = rules.faults(s, after: old, says: says, english: r.english); if weight(f) >= 3 { break }
                    spoken = s; at = passed(); first(Line(ne: s, ro: Sounds.latin(s), en: r.english))
                }
                try Task.checkCancellation(); var r = rules.read(text); r.nepali = rules.straight(r.nepali, after: heard); guard !r.nepali.isEmpty else { continue }
                var f = rules.faults(r.nepali, after: old, says: says, english: r.english)
                if let spoken, weight(f) >= 3 { r.nepali = spoken; f = rules.faults(spoken, after: old, says: says, english: r.english) } // what's wrong stands in the rest: that isn't said
                if best == nil || weight(f) < weight(best!.faults) { best = (r.means, r.english, r.nepali, f) }
            }
            guard let b = best else { throw Trouble.nothingToSay }
            isLoose = false; turns.append(TalkTurn(reply: b.nepali, means: b.means, english: b.english)); note(heard, b.means, b.english, b.nepali, passed(), tries, b.faults, before); records[records.count - 1].first = at ?? passed()
            return Reply(line: Line(ne: b.nepali, ro: Sounds.latin(b.nepali), en: b.english), faults: b.faults)
        } catch { turns = before; throw error }
    }
    private func hint(_ f: [Fault]) -> String {
        guard let a = f.first(where: { $0.what.hasPrefix("again about: ") }) else { return " (Say it another way.)" }
        return " (Not about \(a.what.dropFirst(13)) again, answer what they said.)"
    }
    /// How long the learner waited, as the app measured it.
    public func waited(sound: Int, pause: Int?) { guard let i = records.indices.last else { return }; records[i].sound = sound; records[i].pause = pause }
    public enum Trouble: Error { case nothingToSay }

    private func note(_ heard: String, _ means: String, _ plan: String, _ reply: String, _ ms: Int, _ tries: Int, _ f: [Fault], _ before: [TalkTurn]) {
        var signs: [Record.Sign] = []; let small = { (s: String) in Set(TalkRules.nepali(s).map(TalkRules.plain)) }
        if rules.isLost(heard) { signs.append(.didntUnderstand) }
        if let last = before.last(where: \.isLearner) { let a = small(last.text), b = small(heard); if b.count > 1, Double(a.intersection(b).count) >= 0.7 * Double(max(a.count, b.count)) { signs.append(.repeated) } }
        // A sign tells about the reply before it: that's the one that wasn't understood or answered.
        if !signs.isEmpty, !records.isEmpty { records[records.count - 1].signs += signs }
        records.append(Record(heard: heard, means: means, plan: plan, reply: reply, ms: ms, tries: tries, check: f.map(\.what), signs: [], aim: aim.isEmpty ? nil : aim))
    }
    /// The learner said nothing, or tapped "That's off".
    public func mark(_ s: Record.Sign) { guard let i = records.indices.last, !records[i].signs.contains(s) else { return }; records[i].signs.append(s) }
}
