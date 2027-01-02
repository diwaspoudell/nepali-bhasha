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
    /// One short English sentence, the way it's said at home, in a few ways, the likeliest first. A small model of our own does it.
    func nepali(_ english: String) async throws -> [String]
    /// What a line is about, as numbers. Nil when the phone hasn't got what that needs: then the memory goes by the words alone.
    func sense(_ text: String) async -> [Float]?
}
extension Mind { public func isLoaded() async -> Bool { true }; public func sense(_ text: String) async -> [Float]? { nil } }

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
    /// How long it took to look through the memory before the model was asked.
    public var looked: Int?
}

/// A talk that nobody wrote beforehand. The person answers what was just said, remembers the talk and follows it anywhere.
@MainActor public final class FreeTalk {
    public struct Reply: Sendable, Equatable { public var line: Line, faults: [Fault]
        /// The answer to "How do I say …?", so its meaning belongs to it.
        public var isLesson = false
        /// How the learner's own line is usually said, when it had a slip and there's a checked line for it.
        public var better: Line?
    }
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
    private let now: @Sendable () -> Date, calendar: Calendar, look = Recall.shared
    /// Which talk this is, in the memory.
    private var began: Int
    /// What the learner wants to talk about, from the questions at the start.
    private let wants: [String]
    /// What this talk makes room for. The person has only its topic on their mind, and the learner hears nothing of it.
    public private(set) var room: String?
    private var topic: String? { room.flatMap { home.growth.topic($0) } }
    private var noticed = Noticing(), isCounted = false
    /// How many times in a row the learner said nothing, or didn't follow.
    private var stuck = 0
    /// For somebody who's stuck: a checked line or two that would answer what was just said, or that belong to what this talk makes room for, or that ask for help. To hear and to say. The talk goes on without them.
    public func offers() -> [Line] {
        guard stuck >= (level == "beginner" ? 1 : 2) else { return [] }
        let last = turns.last { !$0.isLearner }?.english ?? "", c = TalkCourse.shared
        for k in [c.answering(last), room, "repair"].compactMap({ $0 }) { let l = (c[k]?.offer ?? []).compactMap { Checked.shared.meaning(of: $0) }; if !l.isEmpty { for x in l { noticed.show(x.ne) }; return l } }
        return []
    }
    /// All that this person knows, ready to be searched. Worked out once for a talk, and grows with it.
    private var known: [Recall.Entry]?

    public init(_ place: Place, level: String = "", home: Household = Household(), wants: [String] = [], mind: any Mind, rules: TalkRules = .shared, calendar: Calendar = .current, now: @escaping @Sendable () -> Date = { Date() }) { self.place = place; self.wants = wants; self.level = level; self.home = home.movedIn(rules, calendar); self.mind = mind; self.rules = rules; self.calendar = calendar; self.now = now; began = Int(now().timeIntervalSince1970) }

    /// What the family knows by now, before the talk begins.
    public func remind(_ h: Household) { if turns.isEmpty { home = h.movedIn(rules, calendar); known = nil } }
    /// They speak first, with a line that's already there.
    public func open(_ line: Line) { turns.append(TalkTurn(reply: line.ne, means: "", english: line.en)) }
    /// They speak at once: with what was thought of before, or with one of the lines that are there for what this talk makes room for. Nil when they've spoken already. The model still has to read the talk: `settle` before the first answer.
    public func beginAtOnce() -> Line? {
        guard turns.isEmpty else { return nil }; let who = place.person; room = home.aim(who, wants)
        let ready = home.opening(who, level, now(), calendar); if ready == nil, let room { home.begins(room) }
        let l = ready ?? room.flatMap { home.growth.first($0) } ?? place.opens.randomElement()!; home.opened(who); open(l); return l
    }
    /// What they said last, for going on after a break.
    public var lastLine: Line? { turns.last { !$0.isLearner }.map { Line(ne: $0.text, ro: Sounds.latin($0.text), en: $0.english ?? "") } }
    public func settle() async throws { try await load(); _ = await everything() } // what they know is worked out here too, or the first answer waits for it
    /// A talk as it stands, for when the app is closed in the middle of it. What was said is in the memory already.
    public struct Open: Codable, Sendable { var turns: [TalkTurn], records: [Record], began: Int, from: Int, room: String?, noticed: Noticing }
    public var asItStands: Open { Open(turns: turns, records: records, began: began, from: from, room: room, noticed: noticed) }
    /// Goes on with it, as if nothing had been in between.
    public func goOn(_ o: Open) { guard turns.isEmpty else { return }; (turns, records, began, from, room, noticed) = (o.turns, o.records, o.began, o.from, o.room, o.noticed) }
    /// What happened to them today. Thought up once a day, and then it stays so.
    public func thinkOfTheDay() async throws -> Household {
        let who = place.person; if let r = home.dayRequest(who, now(), rules, calendar) { let t = try await mind.write(r, seed: Int(now().timeIntervalSince1970 / 86400) + who.count); home.keepDay(who, t, now(), rules, calendar); known = nil }; return home
    }
    /// Thinks of what they'll open with next time, and changes nothing else. For when nobody is waiting.
    public func thinkAhead() async throws -> Household {
        guard turns.isEmpty, home.opening(place.person, level, now(), calendar) == nil else { return home }
        let l = try await begin(); home.getReady(place.person, l, level, aim: room, now(), calendar); turns = []; return home
    }
    /// They speak first, with something of their day or of the last talk. Falls back on a line of the place.
    public func begin() async throws -> Line {
        if turns.contains(where: \.isLearner), let l = lastLine { try await load(); return l } // it broke off: go on where it was
        turns = []
        _ = try await thinkOfTheDay(); try await load(); if let l = try await opener() { return l }; let l = place.opens.randomElement()!; open(l); try await load(); return l
    }
    /// The first line has time: nobody waits for an answer yet. Each try is read back into English, and what comes back differently, or odd, isn't said.
    private func opener() async throws -> Line? {
        var asked = TalkTurn(learner: rules.file.enter), best: (line: Line, means: String, score: Double, at: Int)?, last = 0; let told = lastTold()
        if let topic, told == nil || home.growth.n % 2 == 0 { asked.note = rules.note([asked], topic: topic) } else { asked.note = rules.note([asked], recall: today() + [told].compactMap { $0 }) } // every other time they go on from what they were told
        for i in 0..<3 where (best?.score ?? -1) < 0.4 {
            var text = ""; let again = isLoose; isLoose = true; last = i
            for try await t in mind.say(asked.text + (asked.note ?? "") + (i > 0 ? " (Something else.)" : ""), most: 90, again: again) { text = t }
            // now and then it writes both lines as one: "Nothing yet. Did you eat?"
            let start = "nothing yet", isOne = !text.contains("\n") && text.lowercased().hasPrefix(start); if isOne { text = start + "\n" + text.dropFirst(start.count).drop { !$0.isLetter } }
            let r = rules.read(text, isOver: true); guard !r.said.isEmpty else { continue }
            let english = r.said.joined(separator: " "), said = try await nepali(r.own, r.said, after: "", [])
            let bad = rules.faults(said, after: [], says: rules.people[place.person]!.says, english: english).map(\.weight).reduce(0, +), score = rules.closeness(english, try await mind.write(rules.backwards(said), seed: 1)) - 0.3 * Double(bad)
            if score > best?.score ?? -9 { best = (Line(ne: said, ro: Sounds.latin(said), en: english), r.means, score, isOne ? -1 : i) } // written as one it would go on like that, so the model reads it again in two
        }
        guard let b = best, b.score > 0 else { return nil }
        open(b.line); if b.at == last { isLoose = false } else { try await load() } // the model has to know which of them was said
        return b.line
    }

    // MARK: what comes to mind

    /// Their day, and what the learner told them last: what they could begin with, when it isn't what the talk makes room for.
    private func today() -> [String] { (home.members[place.person]?.days[Household.key(now(), calendar)] ?? []).map { "today: " + $0 } }
    private func lastTold() -> String? {
        let who = place.person
        return home.memory.all.last { $0.by == "them" && $0.knows.contains(who) && $0.talk != began && !look.isQuestion($0.ne) && look.words($0.ne + " " + $0.en).count > 1 }.map { Household.told($0, who, now(), rules, calendar) }
    }
    private func everything() async -> [Recall.Entry] {
        if let known { return known }; let who = place.person; var k = look.life(of: who)
        let day = home.members[who]?.days[Household.key(now(), calendar)] ?? [], before = home.growth.told(who) // their day, and what was on their mind in earlier talks, is simply so, like the rest of their life
        for (i, d) in (day + before).enumerated() { let x = FamilyMemory.Kept(ne: "", en: d, by: "", knows: [who], day: "", talk: 0, v: await mind.sense(look.keeping(FamilyMemory.Kept(ne: "", en: d, by: "", knows: [who], day: "", talk: 0))).map(FamilyMemory.packed)); var e = look.entry(x); e.kept = nil; e.isDay = i < day.count; k.append(e) }
        k += home.memory.all.filter { $0.knows.contains(who) }.map(look.entry); known = k; return k
    }
    /// What goes beside a line, and nothing else does: what this line brings up. A question that nothing answers gets that said, or the model makes something up. Asked what was said before, only what was said is looked through, and less is enough. The same as recall() in tools/talk/memory.py.
    private func recalled(_ line: String) async -> [String] {
        guard !rules.isLost(line) else { return [] }
        let who = place.person, back = rules.looksBack(line), here = turns.count - from, asked = look.isQuestion(line), own = look.isAboutThem(line, who)
        if asked, own, look.isAboutToday(line) { _ = try? await thinkOfTheDay() } // nobody had time for that before the talk
        if asked, own, look.isAboutToday(line), let day = home.members[who]?.days[Household.key(now(), calendar)], !day.isEmpty { return day.map { "today: " + $0 } }
        var k = await everything(); let mine = back && asked && look.isTheirs(line) // what did I say?
        let these = k.indices.filter { k[$0].kept?.talk == began }; for i in these.suffix(here).reversed() { k.remove(at: i) } // what the model still has in front of it isn't looked for
        if !asked { k = k.filter { $0.kept != nil } } // their own life comes up when they're asked about it, not when the learner tells some news
        k = k.filter { back ? $0.kept != nil : $0.kept?.by != who }.filter { e in guard let x = e.kept, x.by == "them" else { return !mine }; let l = x.ne.isEmpty ? x.en : x.ne; return !look.isQuestion(l) && !rules.isLost(l) && e.words.count > 1 } // what they only asked, or हजुर, tells nothing about them
        var got = look.find(line, await mind.sense(look.asking(line)), in: k, floor: back ? look.file.floor - 1.5 : nil, words: mine ? 1.5 : 1, life: look.isAboutOldDays(line) ? nil : look.file.lifeFloor).map { $0.at }
        if got.isEmpty, mine { got = Array(k.indices.suffix(2).reversed()) } // nothing stands out: the newest two things they told
        let told = got.map { i in k[i].kept.map { Household.told($0, who, now(), rules, calendar) } ?? k[i].en }
        if told.isEmpty, turns.count < 9, topic.flatMap(Growth.fact) != nil { return [] } // "and what did he do?" is about what they've just begun to tell, and that stands at the top
        return told.isEmpty && asked && (back || look.couldBeTold(line, who)) && !own && !look.isAboutAView(line) && [nil, rules.file.acts.last?[1]].contains(rules.act(line)) ? [look.file.nothing] : told
    }
    /// The memory grows with the talk: both lines go in as they were said.
    private func keep(_ asked: TalkTurn, _ reply: TalkTurn) {
        let n = home.memory.all.count, day = Household.key(now(), calendar); home.memory.keep(asked, reply.means ?? "", with: place.person, day: day, talk: began, rules); home.memory.keep(reply, reply.english ?? "", with: place.person, day: day, talk: began, rules)
        let new = home.memory.all.suffix(max(0, home.memory.all.count - n)); known?.append(contentsOf: new.map(look.entry))
    }

    // MARK: after the talk

    /// The talk is over. What was said is in the memory already. What of it they'd tell at home is owed until `remember` has gone through it, also when the app is closed in between.
    public func close() -> Household {
        if turns.contains(where: \.isLearner) { home.owe(place.person, began, now()) }
        if noticed.count > 0, !isCounted { isCounted = true; home.grow(place.person, noticed, aim: room, about: Household.drawn(place.person, now(), rules, calendar).0, heard: turns.filter { !$0.isLearner }.map(\.text)) }; return home
    }
    /// After the talk: every new line gets its numbers, and what may be known at home is passed on.
    public func remember() async throws -> Household {
        for i in home.memory.bare { try Task.checkCancellation(); guard let v = await mind.sense(look.keeping(home.memory.all[i])) else { break }; home.memory.set(i, v) }
        while let o = home.owed.first {
            var h = home; let free = Array(h.openToAll(o.who, o.talk ?? 0, rules, look).suffix(9))
            if !free.isEmpty { h.pass(o.who, free, try await mind.write(Household.passRequest(o.who, free.map { h.memory.all[$0].en }, rules), seed: 3), rules) }
            h.paid(); home = h
        }
        return home
    }

    private func load() async throws {
        if room == nil { room = home.aim(place.person, wants) }; var head = home.head(place.person, now(), calendar); head.wants = [topic].compactMap { $0 }
        isLoose = false; try await mind.load(rules.loaded(place.person, Array(turns[from...]), level: level, head: head))
    }
    /// After a reply, while they still speak: a talk that got long is read again from its newest turns.
    public func tidy() async throws { guard turns.count - from > Self.most else { return }; from = turns.count - Self.stays; if turns[from].isLearner { from += 1 }; try await load() }

    /// What they say back. Written once, and `first` gets the first sentence as soon as it's there and nothing is wrong with it. Only a heavy fault has it written again.
    /// `isTapped`: a button said it for them, so it's nothing they managed.
    public func answer(_ heard: String, isTapped: Bool = false, first: (Line) -> Void = { _ in }) async throws -> Reply {
        past = (turns, home.memory, records, known, noticed, stuck); let theirs = turns.filter { !$0.isLearner }.map(\.text), asked = turns.last { !$0.isLearner }?.english ?? "", r = try await reply(to: heard, first: first)
        if !isTapped { noticed.hear(heard, after: theirs, isAsking: rules.howTo(heard) != nil || rules.asksMeaning(heard) != nil, asked: asked) }
        stuck = rules.isLost(heard) ? stuck + 1 : 0
        if r.isLesson { noticed.show(r.line.ne) }; if let b = r.better { noticed.show(b.ne) }; return r
    }
    private func reply(to heard: String, first: (Line) -> Void) async throws -> Reply {
        if let r = try await taught(heard) { first(r.line); return r }
        do { if await !mind.isLoaded() { try await load() }; return try await once(heard, first: first) }
        catch let e where e is CancellationError || e is Trouble { throw e }
        catch { try Task.checkCancellation(); try await load(); return try await once(heard, first: first) } // the model broke off or was let go: read it all again, once
    }
    /// How it all was before the last line.
    private var past: (turns: [TalkTurn], memory: FamilyMemory, records: [Record], known: [Recall.Entry]?, noticed: Noticing, stuck: Int)?
    /// The learner hadn't finished: what was answered already, before anybody heard it, never happened, neither here nor in the memory nor for the model.
    public func takeBack() { guard let p = past, turns.count > p.turns.count else { return }; turns = p.turns; home.memory = p.memory; records = p.records; known = p.known; noticed = p.noticed; stuck = p.stuck; past = nil; isLoose = true }
    private func once(_ heard: String, first: (Line) -> Void) async throws -> Reply {
        let clock = ContinuousClock(), start = clock.now, before = turns, who = place.person, says = rules.people[who]!.says; var asked = TalkTurn(learner: heard)
        aim = rules.hint(before + [asked]); asked.note = rules.note(before + [asked], aim: aim, recall: await recalled(heard)); turns.append(asked); let looked = Int((clock.now - start) / .milliseconds(1))
        /// Their own line said back, or something that doesn't answer it.
        let echo = { [rules, look] (s: String, m: String) -> [Fault] in
            if m.contains(" "), !m.contains("?"), heard != rules.file.enter, !rules.isLost(heard), look.isQuestion(heard) { return [Fault(weight: 3, what: "took a question for an answer")] } // कोसँग हार्नुभयो? isn't "Yes, I lost."
            if rules.isUnclear(heard) || !rules.isLost(heard), before.suffix(2).contains(where: { ($0.english).map(TalkRules.bag) == TalkRules.bag(s) }) { return [Fault(weight: 3, what: rules.isUnclear(heard) ? "the same words again" : "said before")] }
            if rules.isEcho(s, of: m) { return [Fault(weight: 3, what: "their own line")] }
            guard !rules.isLost(heard), heard != rules.file.enter, let x = rules.miss(m, s) else { return [] }; return [Fault(weight: 3, what: "missing: " + x)]
        }
        /// The very line they said before, in Nepali.
        let same = { [rules] (n: String) -> [Fault] in !rules.isLost(heard) && before.suffix(2).contains { !$0.isLearner && TalkRules.nepali($0.text) == TalkRules.nepali(n) } ? [Fault(weight: 3, what: "said before")] : [] }
        let weight = { (f: [Fault]) in f.map(\.weight).reduce(0, +) }, passed = { Int((clock.now - start) / .milliseconds(1)) }, old = rules.isLost(heard) ? [] : before
        do {
            var best: (means: String, english: String, nepali: String, faults: [Fault])?, spoken: (en: String, ne: String)?, at: Int?, tries = 0
            for i in 0..<2 where spoken == nil && (best.map { weight($0.faults) >= 3 } ?? true) {
                var text = "", said: [String: String] = [:], isOff: String?; tries += 1; let again = isLoose; isLoose = true
                let nepali = { (s: String, own: String) async throws -> String in if let n = said[s] { return n }; let n = try await self.nepali(own, [s], after: heard, old); said[s] = n; return n }
                for try await t in mind.say(heard + (asked.note ?? "") + (i > 0 ? hint(best?.faults ?? []) : ""), most: 130, again: again) {
                    text = t; let r = rules.read(t); guard spoken == nil, let s = r.said.first, said[s] == nil, !rules.needsAll(r.means, s) else { continue }
                    let n = try await nepali(s, r.own), f = rules.faults(n, after: old, says: says, english: s) + echo(s, r.means) + same(n); if weight(f) >= 3 { isOff = s; break }
                    spoken = (s, n); at = passed(); first(Line(ne: n, ro: Sounds.latin(n), en: s))
                }
                try Task.checkCancellation(); let r = rules.read(text, isOver: true); var en = r.said; if let x = isOff ?? (en.first != spoken?.en ? spoken?.en : nil) { en = [x] }; guard !en.isEmpty else { continue }
                var ne: [String] = []; for s in en { ne.append(try await nepali(s, r.own)) }
                var f = rules.faults(ne.joined(separator: " "), after: old, says: says, english: en.joined(separator: " ")) + (spoken == nil ? echo(en.joined(separator: " "), r.means) + same(ne.joined(separator: " ")) : [])
                if let spoken, weight(f) >= 3 { ne = [spoken.ne]; en = [spoken.en]; f = rules.faults(spoken.ne, after: old, says: says, english: spoken.en) } // what's wrong stands in the rest: that isn't said
                if best == nil || weight(f) < weight(best!.faults) { best = (r.means, en.joined(separator: " "), ne.joined(separator: " "), f) }
            }
            guard let b = best else { throw Trouble.nothingToSay }
            isLoose = false; let reply = TalkTurn(reply: b.nepali, means: b.means, english: b.english); turns.append(reply); keep(asked, reply); note(heard, b.means, b.english, b.nepali, passed(), tries, b.faults, before); records[records.count - 1].first = at ?? passed(); records[records.count - 1].looked = looked
            return Reply(line: Line(ne: b.nepali, ro: Sounds.latin(b.nepali), en: b.english), faults: b.faults, better: rules.isLost(heard) ? nil : await better(than: heard, b.means))
        } catch { turns = before; throw error }
    }
    /// "How do I say …?" and "What does … mean?": a checked line, said the way the learner says it to an elder, or nothing. No model makes one up. It's nothing to remember.
    private func taught(_ heard: String) async throws -> Reply? {
        let clock = ContinuousClock(), start = clock.now, before = turns, l: Line?
        if let x = rules.howTo(heard) { let q = await mind.sense(look.asking(x)); l = Checked.shared.line(for: x, q, rules) }
        else if let x = rules.asksMeaning(heard), !TalkRules.nepali(x).isEmpty { l = Checked.shared.meaning(of: x) } else { return nil }
        guard let l else { throw Trouble.unchecked }
        let ms = Int((clock.now - start) / .milliseconds(1)); turns += [TalkTurn(learner: heard), TalkTurn(reply: l.ne, means: heard, english: l.en)]
        note(heard, heard, l.en, l.ne, ms, 1, [], before); records[records.count - 1].first = ms; return Reply(line: l, faults: [], isLesson: true)
    }
    /// The learner's line had a slip. What they meant, as it's usually said, when a checked line says just that.
    private func better(than heard: String, _ means: String) async -> Line? {
        guard rules.hasSlip(heard), let l = Checked.shared.line(for: means, await mind.sense(look.asking(means)), rules), Checked.key(l.ne) != Checked.key(heard) else { return nil }; return l
    }
    /// The model's own Nepali. Marked blind on 30 lines it fits and sounds like home twice as often as the small model's. With a heavy fault in it the small model says the same thing, if it does it better.
    private func nepali(_ own: String, _ english: [String], after line: String, _ old: [TalkTurn]) async throws -> String {
        let en = english.joined(separator: " "), heavy = { [rules, says = rules.people[place.person]!.says] (t: String) in rules.faults(t, after: old, says: says, english: en).map(\.weight).reduce(0, +) }
        let mine = own.isEmpty ? "" : rules.straight(own, after: line, english: en), by = mine.isEmpty ? .max : heavy(mine); if by < 3 { return mine }
        var all: [String] = []; for s in english.flatMap(TalkRules.sentences) { all.append(await picked(try await mind.nepali(s).map { rules.straight($0, after: line, english: s) }, s, old)) }
        let small = all.joined(separator: " "); return mine.isEmpty || !small.isEmpty && heavy(small) < by ? small : mine
    }
    /// The likeliest way with the fewest faults: तिमी and not तपाईं, a word that exists, an ending that fits.
    private func picked(_ ways: [String], _ english: String, _ old: [TalkTurn]) async -> String {
        let says = rules.people[place.person]!.says, wrong = ways.map { rules.faults($0, after: old, says: says, english: english).filter { $0.weight > 1 }.map(\.weight).reduce(0, +) }
        guard let least = wrong.min(), let i = wrong.firstIndex(of: least) else { return "" }
        let good = [ways[i]] + ways.indices.filter { $0 != i && wrong[$0] <= least + 2 }.map { ways[$0] }; guard good.count > 1, // a bookish word is better than the wrong one
              TalkRules.isLongEnough(english), !rules.meaning(english).isEmpty else { return ways[i] }
        return await closer(good, english) ?? ways[i]
    }
    /// The small model sometimes loses the one word that matters: "I think it's brave" came out as "मलाई त साह्रै लाग्छ". Then another of its ways means more of what the English does, and the meaning model sees it. It speaks up only when the likeliest one is far off and another is clearly nearer, so it seldom does.
    private func closer(_ ways: [String], _ english: String) async -> String? {
        let ask = "task: sentence similarity | query: "; guard let e = await mind.sense(ask + english), let v = await mind.sense(ask + ways[0]) else { return nil }
        let first = Self.alike(e, v); guard first < 0.82 else { return nil }; var best = (way: nil as String?, by: first + 0.045)
        for w in ways.dropFirst() { if let v = await mind.sense(ask + w) { let n = Self.alike(e, v); if n >= best.by { best = (w, n) } } }
        return best.way
    }
    private static func alike(_ a: [Float], _ b: [Float]) -> Float { let n = (FamilyMemory.dot(a, a) * FamilyMemory.dot(b, b)).squareRoot(); return n > 0 ? FamilyMemory.dot(a, b) / n : 0 }
    private func hint(_ f: [Fault]) -> String {
        if f.contains(where: { $0.what == "took a question for an answer" }) { return " (Their line is a question to you. Put the question into English first, then answer it.)" }
        if f.contains(where: { $0.what == "the same words again" }) { return " (They didn't understand that. Use other words.)" }
        if f.contains(where: { $0.what == "said before" }) { return " (You said that already. Answer what they said now.)" }
        if f.contains(where: { $0.what == "their own line" }) { return " (That's only what they said. What do you say to it?)" }
        if let m = f.first(where: { $0.what.hasPrefix("missing: ") }), let h = rules.file.missHints[String(m.what.dropFirst(9))] { return " (\(h))" }
        if f.contains(where: { $0.what.hasPrefix("not by name") }) { return " (Call them by name, the way your family does.)" }
        guard let a = f.first(where: { $0.what.hasPrefix("again about: ") }) else { return " (Say it another way.)" }
        return " (Not about \(a.what.dropFirst(13)) again, answer what they said.)"
    }
    /// How long the learner waited, as the app measured it.
    public func waited(sound: Int, pause: Int?) { guard let i = records.indices.last else { return }; records[i].sound = sound; records[i].pause = pause }
    public enum Trouble: Error {
        case nothingToSay
        /// They asked how something is said, and there's no checked line for it.
        case unchecked
    }

    private func note(_ heard: String, _ means: String, _ plan: String, _ reply: String, _ ms: Int, _ tries: Int, _ f: [Fault], _ before: [TalkTurn]) {
        var signs: [Record.Sign] = []; let small = { (s: String) in Set(TalkRules.nepali(s).map(TalkRules.plain)) }
        if rules.isLost(heard) { signs.append(.didntUnderstand) }
        if let last = before.last(where: \.isLearner) { let a = small(last.text), b = small(heard); if b.count > 1, Double(a.intersection(b).count) >= 0.7 * Double(max(a.count, b.count)) { signs.append(.repeated) } }
        // A sign tells about the reply before it: that's the one that wasn't understood or answered.
        if !signs.isEmpty, !records.isEmpty { records[records.count - 1].signs += signs }
        records.append(Record(heard: heard, means: means, plan: plan, reply: reply, ms: ms, tries: tries, check: f.map(\.what), signs: [], aim: aim.isEmpty ? nil : aim))
    }
    /// The learner said nothing, or tapped "That's off".
    public func mark(_ s: Record.Sign) { if s == .silent { stuck += 1 }; guard let i = records.indices.last, !records[i].signs.contains(s) else { return }; records[i].signs.append(s) }
}
