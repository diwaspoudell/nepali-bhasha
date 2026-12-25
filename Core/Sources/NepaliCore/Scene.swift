import Foundation

/// One line to say, or to build from its sounds.
public struct Prompt: Sendable {
    /// Nil for a line that isn't an item, like telling her what the taxi cost.
    public var item: Item? = nil
    public var line: Line, cue: String
    /// The first meeting: the line is shown and heard before it's asked for.
    public var isNew = false
    public var hint = "", note: String?
    /// The parts of a new line this learner hasn't met yet.
    public var newPieces: [[String]] = []
    public var tiles: [[String]] = [], lead: String?
    /// Lines the learner might say instead. Saying one of them is a move of its own.
    public var others: [Item] = []
    /// The stored lines speech is compared with, when they aren't just the one on screen. Empty when there's nothing to compare with, so it's built.
    public var heard: [String]?
    public var canBeSpoken: Bool { heard?.isEmpty != true }
    /// The learner's own word is in the line, so several families' recordings stand in for it.
    public var hasOwnWord: Bool { (heard?.count ?? 1) > 1 }
}
public struct Said: Sendable {
    public var answer: Answer, instead: Item?
    public init(_ a: Answer, instead: Item? = nil) { answer = a; self.instead = instead }
}
public struct Choice: Sendable, Equatable {
    /// What it means to pick this one, for a learner who says it instead. See Meaning.swift.
    public var label: String, note: String, meaning: String?
    public init(_ l: String, _ n: String = "", meaning m: String? = nil) { label = l; note = n; meaning = m }
}

/// How someone stands. The screen decides what that looks like.
public enum Pose: String, Sendable { case wait, open, away, shrug, lean, call, door, rest, ask, glad, serve }

/// What a scene needs from whatever shows it. The app draws it; the tests play it.
@MainActor public protocol Stage: AnyObject {
    func says(_ lines: [Line], _ pose: Pose?, hidingLast: Bool) async throws
    func make(_ p: Prompt) async throws -> Said
    func pick(_ question: String, _ options: [Int], hint: String) async throws -> Int
    func pick(_ question: String, _ options: [String], hint: String) async throws -> Int
    func choose(_ options: [Choice]) async throws -> Int
    /// What someone is called, or whose family it is. Gives back an option's id, the learner's own word, "?" or "-".
    func ask(_ q: Asking) async throws -> String
    func tap(_ label: String, hint: String) async throws
    func pose(_ p: Pose)
    /// Something on the scene's own display changed: the fare, how he stands, what she calls you.
    func changed()
    func pause(_ seconds: Double) async throws
}

/// The state every scene shares: who is learning, what was said, and the next line to teach.
@MainActor open class SceneRun {
    public internal(set) var learner: Learner
    public internal(set) var tonight: Tonight
    public let today: Int, content: Content
    /// Item (or nil), the line, and how it went. Nil means it was new.
    public internal(set) var said: [(item: Item?, ne: String, how: Answer?)] = []
    unowned let stage: Stage
    private var asked: Set<String> = []
    var random: () -> Double, last: String?, message = ""
    /// Called after every answer, so nothing is lost if the app closes.
    public var save: (Learner) -> Void = { _ in }

    init(_ scene: String, learner: Learner, today: Int, stage: Stage, content: Content, random: @escaping () -> Double) {
        self.learner = learner; tonight = Tonight(scene); self.today = today; self.stage = stage; self.content = content; self.random = random
    }

    func shuffled<T>(_ a: [T]) -> [T] { a.enumerated().map { (random(), $0.offset, $0.element) }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2) }
    func strength(_ id: String?) -> Int { id.map(learner.strength) ?? 0 }
    func pick(_ family: String) -> Item? { learner.pick(family, tonight: tonight, in: content) }
    func l(_ k: String) -> Line { content.lines[k]! }
    func hint(_ h: String) -> String { defer { message = "" }; return message.isEmpty ? h : message + " " + h }

    func says(_ lines: Line..., pose: Pose? = nil, hidingLast: Bool = false) async throws { try await stage.says(lines, pose, hidingLast: hidingLast) }

    /// Where an answer is kept, for a question that comes back with someone else.
    func slot(_ key: String) -> String { key }
    /// Asked once and remembered. Whoever wasn't sure is asked again the next evening.
    func ask(_ q: Asking) async throws {
        let slot = slot(q.key)
        var answer = learner.terms[slot] ?? Asking.unsure
        if learner.terms[slot] == nil || (answer == Asking.unsure && !asked.contains(slot)) {
            asked.insert(slot)
            var x = q; x.ask = learner.family(q.ask, in: content)
            x.hint = learner.family(learner.terms[q.key] != nil ? q.again ?? q.hint : q.hint, in: content)
            answer = try await stage.ask(x)
        }
        learner.setTerm(slot, answer); learner.setTerm(q.key, answer); save(learner)
    }

    struct Result {
        var answer: Answer, isNew = false
        var instead: Item? = nil
        var level: Item.Level? = nil
    }

    /// Teaches the line at its first meeting, asks for it from memory after that.
    func line(_ i: Item, hint h: String = "", cue: String? = nil, as other: Line? = nil, tiles: [[String]]? = nil, lead: String? = nil, offer: Bool = false) async throws -> Result {
        let first = strength(i.id) == 0
        let written = other ?? i.line, driver = content.asking(.driver)
        if written.ne.contains(driver.usual.ne) { try await ask(driver) }
        let me = learner, word = me.address(taughtBy: i, in: content), own = word?.kind == .typed && other == nil
        let others = content.items.filter { $0.id != i.id && !$0.isListening && $0.scene == i.scene && strength($0.id) > 0 && !me.heard(as: $0.ne, in: content).isEmpty }.map { me.said($0, in: content) }
        let mine = me.said(i, in: content), build = tiles ?? word?.sounds ?? (i.level == .word && i.sounds != nil ? i.sounds! : Item.words(mine.ne, mine.ro))
        let p = Prompt(item: i, line: me.mine(written, in: content), cue: me.mine(cue ?? i.ask, in: content), isNew: first,
                       hint: hint(own ? (h.isEmpty ? "" : h + " ") + "There's no recording of your own word, so build it." : h), note: i.note.map { me.family($0, in: content) },
                       newPieces: newPieces(i).dropFirst(offer ? 1 : 0).map { $0.map { me.mine($0, in: content) } }, tiles: build, lead: lead, others: others, heard: own ? [] : me.heard(as: written.ne, in: content))
        let r = try await stage.make(p)
        if r.instead != nil { return Result(answer: r.answer, instead: r.instead) }
        learner.answer(i, r.answer, today: today, tonight: &tonight, in: content)
        said.append((i, p.line.ne, first ? nil : r.answer)); last = i.id; save(learner)
        return Result(answer: r.answer, isNew: first, level: i.level)
    }
    func newPieces(_ i: Item) -> [[String]] {
        (i.pieces ?? []).filter { w in
            !content.items.contains { x in strength(x.id) > 0 && x != i && Item.split(w[0]).allSatisfy(Item.split(x.ne).contains) }
        }
    }

    /// The ride or the walk home: one line to repair, always one the learner has met.
    func repair(_ opening: String) async throws {
        var order: [String] = [], latest: [String: Answer?] = [:]
        for s in said { if let i = s.item, strength(i.id) > 0 { if latest[i.id] == nil { order.append(i.id) }; latest.updateValue(s.how, forKey: i.id) } }
        let can = order.count > 1 ? order.filter { $0 != last } : order
        let usable = can.filter { !($0 == "dai" && learner.terms["driver"] == Asking.nobody) }
        func pickFirst(_ a: Answer?) -> String? { usable.first { latest[$0]! == a } }
        guard let id = pickFirst(.missed) ?? pickFirst(.helped) ?? pickFirst(nil) ?? usable.first, let i = content[id] else { return }
        let why = switch latest[id]! { case nil: "One you met tonight, once more"; case .missed: "This one slipped tonight"; default: "One line to keep" }
        _ = try await line(i, hint: opening + why + ".")
    }
}

public extension Content {
    /// A price as an offer: just the number, or asking him to settle for it.
    func offer(_ n: Int, politely: Bool) -> Line {
        let f = fare(n)
        guard politely else { return Line(ne: f.ne, ro: f.ro, en: String(n)) }
        var ro = String(f.ro.dropLast())
        for (a, b) in [(" say", " sayamā"), (" pachās", " pachāsmā")] where ro.hasSuffix(a) { ro = ro.dropLast(a.count) + b; break }
        return Line(ne: String(f.ne.dropLast()) + "मा मिलाउनुस् न।", ro: ro + " milāunus na.", en: "settle for \(n), come on")
    }
}
