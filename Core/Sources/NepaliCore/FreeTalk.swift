import Foundation

/// The model on the phone, as the talk sees it: something to read, something written back.
public protocol Mind: Sendable { func write(_ r: Request, seed: Int) async throws -> String }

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
}

/// A talk that nobody wrote beforehand. The person answers what was just said, remembers the talk and follows it anywhere.
@MainActor public final class FreeTalk {
    public struct Reply: Sendable, Equatable { public var line: Line, faults: [Fault] }
    public let place: Place
    /// Empty, or "beginner": then they keep to short, easy sentences.
    public var level: String
    public private(set) var turns: [TalkTurn] = [], records: [Record] = []
    private let mind: any Mind, rules: TalkRules
    /// How long a reply may take before no further way of saying it is tried.
    public var patience: Duration = .seconds(5)
    /// What the family knows. The app keeps it between talks.
    public private(set) var home: Household
    /// A small aim from the teacher, who the learner never sees. It's for the next answers, and they follow it only when it fits.
    public private(set) var aim = ""
    /// What the learner can do and which words are new to them, for the teacher.
    public var can = "", words: [String] = []
    private var count = 0; private let now: @Sendable () -> Date, calendar: Calendar

    public init(_ place: Place, level: String = "", home: Household = Household(), mind: any Mind, rules: TalkRules = .shared, calendar: Calendar = .current, now: @escaping @Sendable () -> Date = { Date() }) { self.place = place; self.level = level; self.home = home; self.mind = mind; self.rules = rules; self.calendar = calendar; self.now = now }

    /// What the family knows by now, before the talk begins.
    public func remind(_ h: Household) { if turns.isEmpty { home = h } }
    /// They speak first, with a line that's already there.
    public func open(_ line: Line) { turns.append(TalkTurn(reply: line.ne, means: "", english: line.en)) }
    /// They speak first, with something of their day or of the last talk. Falls back on a line of the place.
    public func begin() async throws -> Line {
        let who = place.person
        if let r = home.dayRequest(who, now(), rules, calendar) { let t = try await mind.write(r, seed: Int(now().timeIntervalSince1970 / 86400) + who.count); home.keepDay(who, t, now(), calendar) }
        do { let l = try await answer(rules.file.enter).line; turns.removeAll(where: \.isLearner); records = []; return l }
        catch let e as Trouble { _ = e; let l = place.opens.randomElement()!; open(l); return l }
    }
    /// Between turns, while they speak or the learner thinks: the teacher looks at the talk.
    public func look() async throws { guard turns.count >= 5, turns.count % 4 == 1 else { return }; aim = Household.aim(from: try await mind.write(Household.aimRequest(place.person, turns, can: can, words: words, rules), seed: 1)) }
    /// After the talk: what stays with this person, and what they'd tell at home.
    public func remember() async throws {
        guard turns.contains(where: \.isLearner) else { return }; let who = place.person
        let told = home.keep(who, try await mind.write(home.rememberRequest(who, turns, rules), seed: 3), now(), rules, calendar)
        if !told.isEmpty { home.pass(who, told, try await mind.write(Household.passRequest(who, told, rules), seed: 3), now(), calendar) }
    }

    /// What they say back. The model decides what to answer, says it in up to three ways, and the best way is taken.
    public func answer(_ heard: String) async throws -> Reply {
        let clock = ContinuousClock(), start = clock.now, before = turns; count += 1; let seed = count
        turns.append(TalkTurn(learner: heard)); let talk = turns, who = place.person, head = home.head(who, now(), talk, aim: aim, rules, calendar)
        do {
            var (means, english) = ("", ""), isAgain = true
            for i in 0..<3 where isAgain {
                var r = rules.planning(who, talk, level: level, head: head); if i > 0 { r.warmth = 0.9 }
                guard let p = TalkRules.plan(from: try await mind.write(r, seed: seed * 10 + i)) else { continue }
                (means, english) = p; isAgain = rules.isAgain(english, talk)
            }
            guard !english.isEmpty else { throw Trouble.nothingToSay }
            var ways: [(String, [Fault])] = []
            for i in 0..<3 where i == 0 || clock.now - start < patience || ways.allSatisfy({ !$0.1.isEmpty }) {
                var r = rules.saying(who, talk, english, level: level, head: head); if i > 0 { r.warmth = 0.9 }
                let t = try await mind.write(r, seed: seed * 10 + i).trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\n").first.map(String.init) ?? ""
                if !t.isEmpty, !ways.contains(where: { $0.0 == t }) { ways.append((t, rules.faults(t, after: rules.isLost(heard) ? [] : before, says: rules.people[who]!.says))) }
            }
            let weight = { (f: [Fault]) in f.map(\.weight).reduce(0, +) }
            guard let least = ways.map({ weight($0.1) }).min() else { throw Trouble.nothingToSay }
            let best = ways.filter { weight($0.1) == least }; var pick = 0
            if best.count > 1, clock.now - start < patience {
                let a = try await mind.write(rules.picking(who, english, best.map(\.0), head: head), seed: seed).unicodeScalars.first { ("A"..."C").contains($0) }
                pick = min(best.count - 1, Int((a?.value ?? 65) - 65))
            }
            try Task.checkCancellation()
            let said = best[pick]; turns.append(TalkTurn(reply: said.0, means: means, english: english))
            let t = clock.now - start; note(heard, means, english, said.0, Int(t / .milliseconds(1)), ways.count, said.1, before)
            return Reply(line: Line(ne: said.0, ro: Sounds.latin(said.0), en: english), faults: said.1)
        } catch { turns = before; throw error }
    }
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
