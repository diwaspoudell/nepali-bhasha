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
    /// The stored line speech is compared with, when the shown line carries the learner's own term of address.
    public var spokenAs: String?
    /// The stored line to play aloud, when the shown line has no recording of its own.
    public var voiceAs: String?
}

/// A term of address the learner chose. The course is written with āmā and dāi; nobody is assumed to say either.
public struct AddressTerm: Sendable, Equatable {
    public var display: String, ne: String, ro: String
    public static let options: [String: [String]] = [
        "mother": ["Āmā", "Mummy", "Aunty", "Hajur Āmā"],
        "father": ["Bābā", "Daddy", "Uncle", "Hajur Bābā"],
        "driver": ["Dāi", "Didī", "Uncle", "Aunty", "No term"],
    ]
    private static let written: [String: (String, String)] = [
        "Āmā": ("आमा", "āmā"), "Mummy": ("ममी", "mummy"), "Aunty": ("आन्टी", "aunty"), "Hajur Āmā": ("हजुर आमा", "hajur āmā"),
        "Bābā": ("बुबा", "bābā"), "Daddy": ("ड्याडी", "daddy"), "Uncle": ("अङ्कल", "uncle"), "Hajur Bābā": ("हजुर बुबा", "hajur bābā"),
        "Dāi": ("दाइ", "dāi"), "Didī": ("दिदी", "didī"), "No term": ("", ""),
    ]
    public init(_ display: String) {
        self.display = display
        let w = Self.written[display]; ne = w?.0 ?? display; ro = w?.1 ?? display.lowercased()
    }
    /// True when this is the term the course lines were written and recorded with.
    public func isWritten(for key: String) -> Bool { display == (key == "mother" ? "Āmā" : key == "driver" ? "Dāi" : "Bābā") }
    /// The same text with this term in place of the written one. English glosses follow too.
    public func adapt(_ text: String, for key: String) -> String {
        if isWritten(for: key) { return text }
        var t = text
        if ne.isEmpty { // no term at all: the line stands on its own politeness
            for (a, b) in [(" दाइ।", "।"), (" दाइ,", ","), (" dāi.", "."), (" dāi,", ","), (", brother", ""), (" brother", ""), ("Call him “brother”", "Address him warmly"), ("call him brother", "address him warmly"),
                           (" आमा।", "।"), (" आमा,", ","), (" āmā.", "."), (" āmā,", ","), (", mother", ""), (" mother", "")] { t = t.replacingOccurrences(of: a, with: b) }
            return t
        }
        let pairs: [(String, String)] = key == "mother"
            ? [("आमा", ne), ("āmā", ro), ("“mother”", "“\(display)”"), (", mother", ", \(display)"), (" mother", " \(display)"), ("Mother", display)]
            : [("दाइ", ne), ("dāi", ro), ("older brother", display), ("“brother”", "“\(display)”"), (", brother", ", \(display)"), (" brother", " \(display)")]
        for (a, b) in pairs { t = t.replacingOccurrences(of: a, with: b) }
        return t
    }
    public func adapt(_ line: Line, for key: String) -> Line {
        Line(ne: adapt(line.ne, for: key), ro: adapt(line.ro, for: key), en: adapt(line.en, for: key))
    }
    /// An item as this learner says it, for lists outside the scenes.
    public func adapt(_ item: Item, for key: String) -> Item {
        var i = item; i.ne = adapt(i.ne, for: key); i.ro = adapt(i.ro, for: key); i.en = adapt(i.en, for: key); i.ask = adapt(i.ask, for: key)
        return i
    }
}

public extension Learner {
    /// An item with the learner's own term of address in it, once they have chosen one.
    func said(_ item: Item) -> Item {
        let key = item.scene == "dinner" ? "mother" : item.scene == "taxi" ? "driver" : nil
        guard let key, let have = terms[key] else { return item }
        return AddressTerm(have).adapt(item, for: key)
    }
}
public struct Said: Sendable {
    public var answer: Answer, instead: Item?
    public init(_ a: Answer, instead: Item? = nil) { answer = a; self.instead = instead }
}
public struct Choice: Sendable, Equatable { public var label: String, note: String; public init(_ l: String, _ n: String = "") { label = l; note = n } }

/// How someone stands. The screen decides what that looks like.
public enum Pose: String, Sendable { case wait, open, away, shrug, lean, call, door, rest, ask, glad, serve }

/// What a scene needs from whatever shows it. The app draws it; the tests play it.
@MainActor public protocol Stage: AnyObject {
    func says(_ lines: [Line], _ pose: Pose?, hidingLast: Bool) async throws
    func make(_ p: Prompt) async throws -> Said
    func pick(_ question: String, _ options: [Int], hint: String) async throws -> Int
    func pick(_ question: String, _ options: [String], hint: String) async throws -> Int
    func choose(_ options: [Choice]) async throws -> Int
    /// Ask what the learner calls someone: likely options to pick from, or their own words typed in.
    func term(_ question: String, options: [String], hint: String) async throws -> String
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

    /// The term for one person, asked once and remembered. Nothing is assumed before this runs.
    @discardableResult func askTerm(_ key: String, _ question: String, hint: String) async throws -> AddressTerm {
        if let have = learner.terms[key] { return AddressTerm(have) }
        let answer = try await stage.term(question, options: AddressTerm.options[key] ?? [], hint: hint)
        learner.setTerm(key, answer); save(learner)
        return AddressTerm(answer)
    }
    func term(forScene scene: String) -> (key: String, term: AddressTerm)? {
        let key = scene == "dinner" ? "mother" : scene == "taxi" ? "driver" : nil
        guard let key, let have = learner.terms[key] else { return nil }
        return (key, AddressTerm(have))
    }

    struct Result {
        var answer: Answer, isNew = false
        var instead: Item? = nil
        var level: Item.Level? = nil
    }

    /// Teaches the line at its first meeting, asks for it from memory after that.
    func line(_ i: Item, hint h: String = "", cue: String? = nil, as other: Line? = nil, tiles: [[String]]? = nil, lead: String? = nil, offer: Bool = false) async throws -> Result {
        let first = strength(i.id) == 0
        let others = content.items.filter { $0.id != i.id && !$0.isListening && $0.scene == i.scene && strength($0.id) > 0 && Voices.shared.shapes[$0.ne] != nil }
        var shown = other ?? i.line, ask = cue ?? i.ask, note = i.note, pieces = Array(newPieces(i).dropFirst(offer ? 1 : 0)), build = tiles ?? i.tiles, spoken: String?, voice: String?
        if let (key, term) = term(forScene: i.scene), !term.isWritten(for: key) {
            spoken = shown.ne; voice = term.adapt(shown, for: key).ne == shown.ne ? nil : AddressTerm("No term").adapt(shown.ne, for: key)
            shown = term.adapt(shown, for: key); ask = term.adapt(ask, for: key); note = note.map { term.adapt($0, for: key) }
            pieces = pieces.map { [term.adapt($0[0], for: key), term.adapt($0.count > 1 ? $0[1] : "", for: key)] }
            build = (i.id == "aama" || i.id == "dai") && tiles == nil ? [[term.ne, term.ro]] : build.map { [term.adapt($0[0], for: key), term.adapt($0.count > 1 ? $0[1] : "", for: key)] }
            if i.id == "aama" || i.id == "dai" { shown.en = "what you call \(key == "mother" ? "her" : "him")"; note = "Your word for \(key == "mother" ? "her" : "him"), the one you chose." }
        }
        let p = Prompt(item: i, line: shown, cue: ask, isNew: first, hint: hint(h), note: note, newPieces: pieces, tiles: build, lead: lead, others: others, spokenAs: spoken, voiceAs: voice)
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
        let usable = can.filter { !($0 == "dai" && learner.terms["driver"] == "No term") }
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
