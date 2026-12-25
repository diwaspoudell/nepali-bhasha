import NepaliCore
import SwiftUI

/// One line being said or built, from the first try to the answer.
@MainActor @Observable final class Making: Identifiable {
    enum Trouble: Equatable { case unheard, wrongTile, other(String?), understood(String) }
    let prompt: Prompt, order: [[String]]
    var used: [Int] = []
    var misses = 0
    var helped = false
    var trouble: Trouble?
    var instead: Item?
    /// The finished line is on screen: at a first meeting, and after misses.
    var isShown: Bool
    var isBuilding: Bool
    var isBusy = false
    /// The small model is working out what they meant.
    var isThinking = false
    var isDone = false

    init(_ p: Prompt, pace: Pace, known: [Item], building: Bool) {
        prompt = p; isShown = p.isNew; isBuilding = building
        // wrong tiles come from lines this learner has met, so telling them apart is practice too
        let word = p.item?.level == .word, pool = Self.pool(p, word: word, known: known); var have = Set(p.tiles.map { $0[0] }), wrong: [[String]] = []
        for t in pool.prefix(14).shuffled() where wrong.count < (p.isNew || pace == .slow ? 1 : pace == .quick ? 3 : 2) && have.insert(t[0]).inserted { wrong.append(t) }
        order = (p.tiles + wrong).shuffled()
    }
    private static func pool(_ p: Prompt, word: Bool, known: [Item]) -> [[String]] {
        let all = Content.shared.items.filter { !$0.isListening && $0 != p.item }, mine = Set(known.map(\.id))
        guard p.item != nil else { return Content.shared.hundreds.values.map { $0 } + all.filter { $0.level > .word }.flatMap(\.tiles) }
        let fits = all.filter { word ? $0.level == .word && $0.sounds != nil : $0.level > .word || mine.contains($0.id) }
        return (fits.filter { mine.contains($0.id) } + fits.filter { !mine.contains($0.id) && $0.scene == p.item?.scene }).flatMap(\.tiles)
    }

    var next: [String]? { used.count < prompt.tiles.count ? prompt.tiles[used.count] : nil }
    var isSyllables: Bool { order.allSatisfy { $0[0].utf16.count < 6 } }
    var answer: Answer { misses == 0 && !helped ? .easy : misses < 2 ? .helped : .missed }
}

/// Plays a scene on the screen: what the core asks for becomes something to see, hear and do.
@MainActor @Observable final class Play: Stage {
    enum Panel { case none, tap(String, hint: String), numbers(String, [Int], hint: String), words(String, [String], hint: String), choose([Choice]), asking(Asking), make(Making) }
    struct Caption: Equatable { var lines: [Line], hidesLast = false, isKnown = false, isOpen = false }
    private(set) var panel = Panel.none
    private(set) var caption: Caption?
    /// Goes up whenever the scene's own numbers changed, so the display above reads them again.
    private(set) var beat = 0
    let reel = Reel(), ears = Microphone()
    let role: Voices.Role
    @ObservationIgnored private let store: Store
    @ObservationIgnored var whereNow: () -> Place = { .sky }
    @ObservationIgnored var voicePitch: () -> Double = { 1 }
    @ObservationIgnored private var answer: ((Any) -> Void)?
    @ObservationIgnored private var fail: (() -> Void)?
    @ObservationIgnored private var resting = Pose.wait
    @ObservationIgnored var onKnock: () -> Void = {}
    /// Set when speaking isn't possible or not wanted, for the rest of the evening.
    var prefersBuilding = false
    var isFast = false
    /// What came of speaking instead of picking a move.
    private(set) var aside: String?

    init(_ role: Voices.Role, store: Store) { self.role = role; self.store = store; reel.speaking = { [weak self] in self?.talking == true ? Player.shared.mouth : 0 } }
    @ObservationIgnored private var talking = false

    /// The scene as the small model knows it, when there is one.
    var scene: String? { role == .driver ? "taxi" : role == .mother ? "dinner" : nil }
    var showsRoman: Bool { store.learner.showsRoman }

    // MARK: what the core asks for

    func says(_ lines: [Line], _ pose: Pose?, hidingLast: Bool) async throws {
        try Task.checkCancellation()
        if let pose { turn(pose); resting = pose }
        let key = lines.map(\.ne).joined(separator: " ")
        caption = Caption(lines: lines, hidesLast: hidingLast, isKnown: store.timesHeard(key) > 1 && store.learner.pace != .slow)
        for l in lines { try await speak(l.ne, slowly: store.learner.pace == .slow) }
        if !hidingLast { store.heard(key) }
    }
    func make(_ p: Prompt) async throws -> Said {
        let known = store.learner.memory.keys.compactMap { Content.shared[$0] }.filter { !$0.isListening }
        let m = Making(p, pace: store.learner.pace, known: known, building: prefersBuilding || ears.state == .off || !p.canBeSpoken)
        if m.prompt.isNew { Task { await introduce(m) } }
        return try await ask(.make(m))
    }
    func pick(_ q: String, _ o: [Int], hint: String) async throws -> Int {
        let n: Int = try await ask(.numbers(q, o, hint: hint))
        if caption?.hidesLast == true { caption?.hidesLast = false; Player.shared.knock(.good) }
        return n
    }
    func pick(_ q: String, _ o: [String], hint: String) async throws -> Int { try await ask(.words(q, o, hint: hint)) }
    func choose(_ o: [Choice]) async throws -> Int { aside = nil; return try await ask(.choose(o)) }
    func ask(_ q: Asking) async throws -> String {
        caption = nil
        let v: String = try await ask(.asking(q))
        if let o = q.options.first(where: { $0.id == v }), !o.ne.isEmpty { Task { await Player.shared.say(o.ne) } }
        return v
    }
    func tap(_ label: String, hint: String) async throws {
        caption = nil
        if resting == .door, case .street = whereNow() { reel.turn(.door, gone: true); Player.shared.knock(.leaving); try await pause(1) } // he drove off
        let _: Int = try await ask(.tap(label, hint: hint))
        if label == "Knock" { Player.shared.knock(.door); try await pause(0.26); Player.shared.knock(.door); try await pause(0.5); onKnock() }
    }
    func pose(_ p: Pose) { turn(p); resting = p }
    func changed() { beat += 1 }
    func pause(_ s: Double) async throws { if s > 1 { caption = nil }; try await Task.sleep(for: .seconds(isFast ? 0.05 : s)) }

    // MARK: what the learner does

    func settle(_ n: Int) { answer?(n) }
    func settle(_ word: String) { answer?(word) }
    /// The recording for a line on screen. It leaves out a word nobody recorded, and it's nil when nothing is left to play.
    func aloud(_ shown: String) -> String? { store.learner.aloud(shown) }
    private func say(_ shown: String, slowly: Bool = false) async { if let l = aloud(shown) { await Player.shared.say(l, slowly: slowly) } }
    /// The scene moves somewhere else: into the car, through the door.
    func move(to p: Place) { whereNow = { p }; caption = nil; resting = p.resting; reel.cut(to: p) }
    func leave() { fail?(); ears.stop(); Player.shared.stop() }
    func hearCaption() { if let c = caption { Task { talking = role != .you; for l in c.lines { await Player.shared.say(l.ne, as: role, slowly: true, voicePitch: voicePitch()) }; talking = false } } }
    func openCaption() { caption?.isOpen = true }

    func hear(_ m: Making) { if !m.prompt.isNew { m.helped = true }; Task { await say(m.prompt.line.ne, slowly: m.helped || m.prompt.isNew) } }
    func place(_ i: Int, _ m: Making) {
        guard !m.isDone, !m.isBusy, !m.used.contains(i), let next = m.next else { return }
        if m.order[i][0] == next[0] {
            m.used.append(i); m.trouble = nil; Player.shared.knock(.fits(m.used.count))
            if m.next == nil { Task { await finish(m) } }
        } else { Player.shared.knock(.wrong); Task { await miss(m, .wrongTile) } }
    }
    func listen(_ m: Making) {
        guard ears.state == .idle, m.prompt.canBeSpoken, !m.isDone, !m.isBusy, !m.isThinking else { return }
        Task {
            Player.shared.pauseForListening(); m.trouble = nil
            let r = await ears.hear(m.prompt, store.learner, own: store.voice)
            Player.shared.resume()
            guard case .make(let now) = panel, now === m, !m.isDone else { return }
            guard let r else { prefersBuilding = true; m.isBuilding = true; if !m.prompt.isNew { m.isShown = false }; return }
            if await ownWords(m, r) { return }
            switch r.heard {
            case .right: if let s = r.shape { store.remember(s, saying: m.prompt.line.ne) }; await finish(m, spoken: true)
            case .nothing: await miss(m, .unheard)
            case .other(let line, let clearly):
                let o = m.prompt.others.first { $0.ne == line }; m.instead = clearly ? o : nil; await miss(m, .other(o?.en))
            }
        }
    }
    /// With the bigger download: what they meant, when it wasn't clearly one of the lines. True when that settled it.
    func ownWords(_ m: Making, _ r: Microphone.Result) async -> Bool {
        if r.heard == .right { return false }
        if case .other(_, clearly: true) = r.heard { return false }
        guard Mind.shared.isReady, let scene = m.prompt.item?.scene else { return false }
        m.isThinking = true; let u = await Mind.shared.understand(r.sound, in: scene); m.isThinking = false
        guard isCurrent(m), let u else { return !isCurrent(m) }
        switch m.prompt.sense(of: u, in: scene) {
        case .unsure: return false
        case .said: await finish(m, spoken: true)
        case .meant: // understood, and the usual way to say it comes next
            m.helped = true; m.trouble = .understood("\(they) understood you. Here's how it's usually said."); await finish(m, noted: true)
        case .instead(let i): m.instead = i; m.trouble = .understood("\(they) took that as “\(i.en)”.")
        case .lost: if let c = caption { m.trouble = .understood("Once more, slowly."); talking = true; for l in c.lines where !c.hidesLast || l != c.lines.last { await Player.shared.say(l.ne, as: role, slowly: true, voicePitch: voicePitch()) }; talking = false } else { return false }
        case .aside(let a): m.trouble = .understood("You \(a.you ?? "said something else")."); await reply(to: a, scene)
        }
        return true
    }
    private var they: String { role == .mother ? "She" : role == .driver ? "He" : "They" }
    private func reply(to a: Meanings.Meaning, _ scene: String) async {
        let l = await Replier(scene).reply(to: a, who: Meanings.all[scene]?.to ?? "someone in Nepal")
        turn(.lean); caption = Caption(lines: [l]); try? await speak(l.ne, slowly: store.learner.pace == .slow); turn(resting)
    }
    /// Says what they want to do instead of tapping it.
    func listen(for o: [Choice], in scene: String) {
        guard ears.state == .idle, case .choose = panel else { return }
        aside = nil
        Task {
            Player.shared.pauseForListening(); let sound = await ears.hearAnything(); Player.shared.resume()
            guard let sound, case .choose(let now) = panel, now == o else { return }
            let u = await Mind.shared.understand(sound, in: scene)
            guard case .choose(let now) = panel, now == o else { return }
            if let u, let i = Meanings.choice(u, among: o) { settle(i); return }
            let m = u.flatMap { u in u.sure < Understood.enough ? nil : Meanings.all[scene]?.meanings.first { $0.id == u.meaning } }
            if let m, let you = m.you { aside = "You \(you)."; await reply(to: m, scene) } else { aside = "\(they) didn't catch that. Say it another way, or pick one." }
        }
    }

    func meant(_ i: Item, _ m: Making) { m.isDone = true; answer?(Said(m.misses < 2 ? .helped : .missed, instead: i)) }

    // MARK: inside

    private func introduce(_ m: Making) async {
        let bits = m.prompt.newPieces.map { $0[0] }
        for w in (bits.count > 1 ? bits : []) + [m.prompt.line.ne] { guard isCurrent(m) else { return }; await say(w, slowly: true); try? await Task.sleep(for: .milliseconds(isFast ? 1 : 140)) }
    }
    private func isCurrent(_ m: Making) -> Bool { if case .make(let now) = panel { now === m && !m.isDone } else { false } }
    private func finish(_ m: Making, spoken: Bool = false, noted: Bool = false) async {
        guard !m.isDone else { return }
        m.isDone = true; m.isShown = true; if !noted { m.trouble = nil }; Player.shared.knock(.done)
        if spoken { try? await Task.sleep(for: .milliseconds(isFast ? 50 : 500)) } else { await say(m.prompt.line.ne) }
        answer?(Said(m.answer))
    }
    /// After every second miss they ask "what?", and the line is shown and said once more before another try from memory.
    private func miss(_ m: Making, _ t: Making.Trouble) async {
        m.misses += 1; m.trouble = t
        guard m.misses % 2 == 0 else { return }
        m.isBusy = true; turn(.lean); let what = (role == .mother && store.learner.isAtHome ? Content.shared.lines["own.what"] : nil) ?? Content.shared.lines["what"]!; caption = Caption(lines: [what])
        try? await speak(what.ne, slowly: false)
        guard isCurrent(m) else { return }
        m.isBusy = false; m.used = []; m.isShown = true; m.isBuilding = m.isBuilding || m.misses > 3; turn(resting)
        await say(m.prompt.line.ne, slowly: true); try? await Task.sleep(for: .milliseconds(isFast ? 1 : 700))
        if isCurrent(m), !m.prompt.isNew { m.isShown = false }
    }
    private func speak(_ line: String, slowly: Bool) async throws {
        talking = true; defer { talking = false }
        if await !Player.shared.say(line, as: role, slowly: slowly, voicePitch: voicePitch()) { try await Task.sleep(for: .milliseconds(isFast ? 1 : 400 + line.count * 45)) }
        try await Task.sleep(for: .milliseconds(isFast ? 1 : 120)); try Task.checkCancellation()
    }
    /// Shows a panel and waits for the answer, or for the learner to leave.
    private func ask<T: Sendable>(_ p: Panel) async throws -> T {
        try Task.checkCancellation()
        defer { answer = nil; fail = nil; panel = .none }
        return try await withCheckedThrowingContinuation { c in
            var waiting = true
            answer = { v in guard waiting, let v = v as? T else { return }; waiting = false; c.resume(returning: v) }
            fail = { guard waiting else { return }; waiting = false; c.resume(throwing: CancellationError()) }
            panel = p
        }
    }
    private func turn(_ p: Pose) { let w = whereNow(); if reel.place != w { reel.cut(to: w, p) } else { reel.turn(p) } }
}
