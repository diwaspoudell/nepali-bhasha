import Foundation

/// What stands on the screen, from top to bottom.
public struct Page: Equatable, Sendable {
    /// What they just said, and whether its meaning stands with it.
    public var theirs: Line?, isMeant: Bool
    public var title: String, cue: String, text: String, rows: [Standing.Row], note: String
    public init(theirs: Line? = nil, isMeant: Bool = false, title: String = "", cue: String = "", text: String = "", rows: [Standing.Row] = [], note: String = "") { self.theirs = theirs; self.isMeant = isMeant; self.title = title; self.cue = cue; self.text = text; self.rows = rows; self.note = note }
}
public struct Option: Equatable, Sendable, Identifiable {
    public enum Style: Sendable { case big, link, chip }
    public var id: String, label: String, style: Style
    public init(_ id: String, _ label: String, _ style: Style = .big) { self.id = id; self.label = label; self.style = style }
}
/// One moment that is the learner's.
public struct Moment: Equatable, Sendable {
    public var page: Page
    /// The line as someone beside them whispers it, once it's needed.
    public var tip: Spoken?
    /// The other thing they can do instead of answering.
    public var out: String?
    /// How the line they need is written, and every other line that may be heard, each with its name.
    public var wanted: [String], names: [String: String]
    /// Words to put an answer together from when they can't talk: the letters, and how they sound.
    public var tiles: [[String]]
    public init(page: Page, tip: Spoken? = nil, out: String? = nil, wanted: [String], names: [String: String], tiles: [[String]]) { self.page = page; self.tip = tip; self.out = out; self.wanted = wanted; self.names = names; self.tiles = tiles }

    /// What was put together: a line's name, or nil when it's none.
    public func reads(_ words: [String]) -> String? {
        // every word is there only once, so a line that says one twice counts with it once
        return names.first { let w = Item.split($0.key); return w == words || w.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } } == words }?.value
    }
}
public extension Moment {
    /// What the listening made of it. It has to be clearly another line before anyone is told that they said another one.
    func caught(_ h: Ear.Heard) -> Caught {
        switch h {
        case .right: .line(names[wanted[0]]!, isBuilt: false)
        case .other(let l, clearly: true): names[l].map { .line($0, isBuilt: false) } ?? .other
        case .other, .nothing: .unclear
        }
    }
}
/// What reached them of an answer.
public enum Caught: Equatable, Sendable {
    /// A line of the course, said or put together silently.
    case line(String, isBuilt: Bool)
    /// Words that make no line of the course.
    case other
    /// Something was said, and nobody can tell what. Nobody is blamed for it.
    case unclear
    case nothing
    /// They took the other thing.
    case out
}

/// What a scene needs from whatever shows it. The app draws it, and the tests play it.
@MainActor public protocol SceneStage: AnyObject {
    func look(_ picture: String, zoom: Double)
    /// Between scenes the picture steps back.
    func away(_ isAway: Bool)
    func show(_ p: Page)
    func choose(_ p: Page, _ o: [Option]) async throws -> String
    func speak(_ line: String, _ r: Voices.Role, slowly: Bool) async throws
    /// It's the learner's turn now.
    func turn()
    func answer(_ m: Moment) async throws -> Caught
    /// The camera, until it has found something with a Nepali word. Nil when there's no camera, or they'd rather not.
    func find(_ p: Page) async throws -> Sight?
    func who(is them: Situation.Who) async throws -> Relation
    func quiet(_ isQuiet: Bool)
    func pause(_ s: Double) async throws
}

/// Plays the first visit and the scenes, like design/scenes/play.js. What happens in them goes into the learner's record, and nothing else does.
@MainActor public final class Playthrough {
    public private(set) var family: Family
    public var save: (Family) -> Void = { _ in }
    private let c: Situations, course: Course
    private unowned let stage: any SceneStage
    private var scene: Situation
    /// What they answered just before, when that's what the learner reacts to.
    private var said: Line?
    /// What the camera found.
    private var thing: Sight?
    private var climb: Climb?, hasOffered = false
    private var me: Standing { family.standing }

    public init(_ f: Family, stage: any SceneStage, content: Situations = .shared, course: Course = .shared) { family = f; self.stage = stage; c = content; self.course = course; scene = content.first }
    /// Changes something and keeps it at once, so that nothing is lost when the app is closed in the middle.
    private func keep(_ work: (inout Family) -> Void) { work(&family); save(family) }
    /// They switched between talking and answering silently, in the middle of a scene.
    public func answersSilently(_ q: Bool) { keep { $0.isQuiet = q } }
    /// When someone takes the first visit again, nothing that goes wrong in it takes anything away.
    private func note(_ line: String, _ what: Happened) { if climb != nil, family.hasVisited, what == .slip || what == .lost { return }; let s = scene.id; keep { $0.standing.note(line, what, in: s) } }
    private func look(_ l: Situation.Look, _ zoom: Double) { stage.look(scene.picture(l), zoom: zoom) }

    /// A line as this learner says it here: hello with their word for this person, and what the camera found.
    func mine(_ id: String) -> Spoken {
        if id == "namaste", scene.asks, let w = family.kin[scene.who.voice.rawValue]?.callword(in: course) {
            let l = c.lines[id]!; return Spoken(id: id, ne: "नमस्ते \(w.ne)" + (w.endsInLatin ? "." : "।"), ro: "namaste \(w.ro)", en: "Hello, with your word", more: "", sound: w.isTyped ? l.ne : "नमस्ते \(w.ne)।")
        }
        if scene.turns.contains(where: { $0.camera && $0.say == [id] }), let t = thing { return Spoken(id: id, ne: t.ne, ro: t.ro, en: t.en, more: "", sound: t.ne) }
        let l = c.lines[id]!; return Spoken(id: id, ne: l.ne, ro: l.ro, en: l.en, more: "", sound: l.ne)
    }
    /// The recording of a line as this learner says it here.
    public func sound(of id: String) -> String { mine(id).sound }
    private func moment(_ want: [String], _ p: Page, tip: Spoken?, out: String?) -> Moment {
        var names: [String: String] = [:]
        for id in c.lines.keys { let m = mine(id); names[m.ne] = id; if m.id == "namaste" { names[c.lines[id]!.ne] = id } }
        let sounds = Dictionary(c.lines.values.flatMap { Item.words($0.ne, $0.ro) }.map { ($0[0], $0) }, uniquingKeysWith: { a, _ in a })
        let need = want.flatMap { let m = mine($0); return Item.words(m.ne, m.ro) }.reduce(into: [[String]]()) { a, x in if !a.contains(where: { $0[0] == x[0] }) { a.append(x) } }
        let more = ["खाएँ", "सन्चै", "छु", "हुन्छ", "गएँ", "नमस्ते"].filter { x in !need.contains { $0[0] == x } }.prefix(need.count > 2 ? 2 : 6 - need.count).compactMap { sounds[$0] }
        return Moment(page: p, tip: tip, out: out, wanted: want.map { mine($0).ne }, names: names, tiles: (need + more).sorted { $0[0] < $1[0] })
    }

    // MARK: one turn

    /// What came of it, or nil when the first visit should end here.
    private func turn(_ t: Situation.Turn, _ start: Standing.Help) async throws -> Happened? {
        let w = scene.who, them = t.them.flatMap { c.theirs[$0] }; var help = start, isKnown = help == .whisper // a whisper gives the meaning away, so nothing about following is learned from it
        look(t.pic ?? (them != nil ? .ask : .rest), 1.18); thing = nil
        if let them { stage.show(Page(theirs: them, isMeant: isKnown)); try await stage.speak(them.ne, w.voice, slowly: isKnown); try await stage.pause(0.35) }
        if t.camera { try await camera(t) }
        stage.turn(); let last = them == nil ? said : nil; said = nil
        func bar(_ isMeant: Bool, _ text: String = "") -> Page { Page(theirs: them ?? last, isMeant: them == nil || isMeant, text: text) }
        var want = t.say, tip: Spoken?, misses = 0, isSecond = false
        if want.count > 1 {
            var p = bar(isKnown); p.cue = isKnown ? "What's true for you?" : t.cue
            want = [try await stage.choose(p, want.map { Option($0, c.lines[$0]!.en, .chip) })]; help = me.help(want[0])
        }
        func page(_ isMeant: Bool) -> Page { var p = bar(isMeant); if tip != nil || (climb == nil && !(help == .none && misses == 0)) { p.cue = t.cue }; return p }
        if help == .whisper { tip = mine(want[0]); stage.show(page(true)); if !t.camera { try await stage.speak(tip!.sound, .passenger, slowly: false) } }
        while true {
            let r = try await stage.answer(moment(want, page(isKnown), tip: tip, out: tip == nil ? "Help me with this" : nil))
            switch r {
            case .line(let id, let isBuilt) where want.contains(id) || t.say.contains(id):
                let what: Happened = isBuilt ? .built : tip != nil ? .helped : isSecond ? .second : .alone
                note(id, what); return try await after(t, what)
            case .unclear: // noise and doubt count for nothing
                stage.show(bar(isKnown, "I couldn't make that out, or I don't know that line yet. That's on me.")); try await stage.pause(1.7); misses += 1; if misses < 3 { continue }
            case .nothing:
                note(want[0], .silent); misses += 1
                if climb?.step(.silent).ask == true, !hasOffered {
                    hasOffered = true
                    if try await stage.choose(Page(title: "Would you rather not talk just now?", text: "You can put your answers together without a sound."), [Option("quiet", "Answer silently"), Option("talk", "I'll talk", .link)]) == "quiet" { keep { $0.isQuiet = true }; stage.quiet(true) }
                }
            case .line, .other: note(want[0], .slip); misses += 1
            case .out: break
            }
            if misses > 2 { stage.show(bar(true, "Someone says it for you, and it goes on.")); try await stage.speak(mine(want[0]).sound, .passenger, slowly: false); return try await after(t, .passed) }
            if r != .out, misses == 1, tip == nil {
                isSecond = r != .nothing; look(.rest, 1.16)
                if let them { stage.show(bar(false, "\(w.they.capitalisedFirst) \(r == .nothing ? "waits, and says it again" : "didn't expect that, and says it again").")); try await stage.speak(them.ne, w.voice, slowly: true) }
                if r == .nothing { continue }
            }
            // help: first what it's about, then the line itself
            guard tip == nil else { try await stage.speak(tip!.sound, .passenger, slowly: true); continue }
            if !isKnown, let them {
                let a = try await meaning(t, bar(false)); isKnown = true
                if a == 0 { note(want[0], .meant) } else {
                    note(want[0], .lost); stage.show(bar(true, a == nil ? "Here's what it means." : "That isn't what \(w.they) asked."))
                    let isOver = climb?.step(.lost).stop == true; try await stage.speak(them.ne, w.voice, slowly: true); try await stage.pause(isOver ? 0.9 : 0.5); if isOver { return nil }
                }
            }
            tip = mine(want[0]); help = .cue; stage.show(page(isKnown)); try await stage.speak(tip!.sound, .passenger, slowly: false)
        }
    }
    /// Which of three things would they do? It shows what was understood, with no Nepali needed. 0 is the one that fits, nil is that they can't follow.
    private func meaning(_ t: Situation.Turn, _ p: Page) async throws -> Int? {
        var p = p; p.cue = "What would you do?"; let n = t.means[0].count
        return Int(try await stage.choose(p, (0..<3).map { ($0 + n) % 3 }.map { Option(String($0), t.means[$0], .chip) } + [Option("lost", "I can't follow \(scene.who.them)", .link)]))
    }
    private func after(_ t: Situation.Turn, _ what: Happened) async throws -> Happened {
        if t.grave { look(.rest, 1.24) } else { look(.glad, 1.22) }
        if let b = t.back.flatMap({ c.theirs[$0] }) { said = b; stage.show(Page(theirs: b, isMeant: me.at(t.say[0]) < 3 || t.grave)); try await stage.speak(b.ne, scene.who.voice, slowly: false) } else { stage.show(Page()) }
        try await stage.pause(what == .alone ? 0.5 : 0.8); return what
    }
    /// They show something from their own table. Without a camera it's the tea on hers.
    private func camera(_ t: Situation.Turn) async throws {
        thing = try await stage.find(Page(cue: "Show \(scene.who.them). Point your iPhone at something near you.", note: "The picture stays on this iPhone."))
        if thing == nil { stage.look("tea-near", zoom: 1) }
        let x = mine(t.say[0]); stage.show(Page(cue: "That's \(x.ne.unmarked), \(x.en.lowercased()).")); try await stage.speak(x.sound, .passenger, slowly: false); try await stage.pause(0.7); look(.ask, 1.2)
    }

    // MARK: the first visit

    /// It gets harder until it's clear where they stand, and ends on something they can do. Taken again later, it only adds to what's known: that's how someone skips ahead.
    public func visit() async throws {
        scene = c.first; said = nil; let isAgain = family.hasVisited; stage.away(true); look(.rest, 1.04)
        let a = try await stage.choose(isAgain ? Page(title: "He asks you again, from the start.", text: "What you answer on your own counts at once. Nothing you can do already gets lost.") : Page(title: "You're at their place, and he's glad you came.", text: "He'll talk to you. Answer when you can. If you can't follow, that's fine."),
                                       [Option("in", "Sit down"), Option("quiet", "I can't talk right now", .link)])
        keep { $0.isQuiet = a == "quiet" }; stage.quiet(a == "quiet"); stage.away(false); climb = Climb(); hasOffered = false; var isListening = false
        defer { climb = nil }
        for t in scene.turns {
            guard isListening else {
                let lost = climb!.lost; guard let what = try await turn(t, .none) else { break }
                // a turn that was helped after a lost one doesn't wipe that out
                if climb!.lost == lost || ![.helped, .passed].contains(what) { isListening = climb!.step(what).listenOnly } else { climb!.unsaid(); isListening = climb!.mute > 1 }
                continue
            }
            let them = c.theirs[t.them!]!, voice = scene.who.voice; look(t.pic ?? .ask, 1.18); stage.show(Page(theirs: them)); try await stage.speak(them.ne, voice, slowly: false); try await stage.pause(0.3)
            let isRight = try await meaning(t, Page(theirs: them)) == 0; note(t.say[0], isRight ? .meant : .lost)
            if isRight { stage.show(Page(theirs: them, text: t.means[0].replacing("^Say", "You nod, and say") + ".")); try await stage.speak(mine(t.say[0]).sound, .you, slowly: false); _ = try await after(t, .meant) }
            else { stage.show(Page(theirs: them, isMeant: true, text: "That one's for later.")); try await stage.pause(1.5) }
            if climb!.step(isRight ? .meant : .lost).stop { break }
        }
        let bye = c.theirs["namaste"]!, knows = me.level("hello", c) > 2, p = Page(theirs: bye, text: "That's him saying goodbye. The same word does.")
        look(.glad, 1.1); stage.show(p); try await stage.speak(bye.ne, scene.who.voice, slowly: false); try await stage.pause(0.4)
        if case .line("namaste", let isBuilt) = try await stage.answer(moment(["namaste"], p, tip: knows ? nil : mine("namaste"), out: "Just wave")) { note("namaste", isBuilt ? .built : knows ? .alone : .helped) }
        keep { $0.standing.finish("first", isFirst: true); $0.hasVisited = true }; stage.away(true); try await stage.pause(0.3)
    }

    // MARK: a scene

    /// One scene from the first word to what came of it. True when they want to see everything they can do.
    @discardableResult public func play(_ s: Situation) async throws -> Bool {
        scene = s; said = nil; let v = s.who.voice.rawValue, before = me
        if s.asks, family.kin[v] == nil { stage.away(true); look(.rest, 1.06); let k = try await stage.who(is: s.who); keep { $0.kin[v] = k } }
        stage.away(false); stage.show(Page()); look(.rest, 1.1); try await stage.pause(0.7)
        for t in s.turns { _ = try await turn(t, me.help(t)) }
        if let q = me.question(s), let o = c.theirs[q] {
            try await stage.pause(0.3); look(.rest, 1.26); stage.show(Page(theirs: o)); try await stage.speak(o.ne, s.who.voice, slowly: false); try await stage.pause(1.3)
            keep { $0.standing.finish(s.id) }; stage.away(true); look(.rest, 1.1); let follows = me.follows(question: q)
            let a = try await stage.choose(Page(theirs: o, title: follows ? "You follow this one. Next time it's yours to answer." : "\(s.who.they.capitalisedFirst) asked one more thing, and you don't have an answer for it yet."),
                                           [Option("what", follows ? "Hear it again" : "What was that?"), Option("on", "Leave it open", .link)])
            if a == "what" { stage.show(Page(theirs: o, isMeant: true)); try await stage.speak(o.ne, s.who.voice, slowly: true); _ = try await stage.choose(Page(theirs: o, isMeant: true, text: "You don't have to answer yet. You'll meet it again."), [Option("on", "Go on")]) }
        } else { keep { $0.standing.finish(s.id) }; stage.away(true) }
        let e = me.ending(since: before, c)
        return try await stage.choose(Page(title: e.title, text: e.text), [Option("on", "What comes next"), Option("all", "Everything you can do", .link)]) == "all"
    }
}
