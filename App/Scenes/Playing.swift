import AVFoundation
import NepaliCore
import SwiftUI

/// One scene on the screen: what `Playthrough` asks for becomes something to see, hear and do.
@MainActor @Observable final class Playing: SceneStage, Identifiable {
    enum Panel: Equatable { case none, choose([Option]), say(Moment), listening(Moment), build(Moment), who(Situation.Who), camera }
    private(set) var page = Page()
    private(set) var panel = Panel.none
    private(set) var isAway = true
    private(set) var isMuted: Bool
    private(set) var isTheirTurn = false
    @ObservationIgnored private(set) var isOver = false
    /// Why they answer silently although they didn't ask for it.
    private(set) var notice = ""
    private(set) var put: [Int] = []
    let reel = Reel(), ears = Microphone(), finding = Finding()
    @ObservationIgnored private(set) var run: Playthrough!
    @ObservationIgnored private var answer: ((String) -> Void)?
    @ObservationIgnored private var fail: (() -> Void)?
    @ObservationIgnored private var work: Task<Void, Never>?
    /// What one turn is in the middle of. The screen doesn't look at any of it.
    private struct Now { var isTalking = false, isSwitched = false, isHeld = false, wantsWhisper = false, isOut = false, isLeft = false, isGone = false, isCut = false, misses = 0, kin = Relation(who: "nobody") }
    @ObservationIgnored private var now = Now()
    /// A test run answers by itself, and doesn't wait as long.
    @ObservationIgnored var stand: ((Moment) async -> Caught)?
    @ObservationIgnored var isFast = false

    init(store: Store, saved: @escaping (Family) -> Void = { _ in }) {
        isMuted = store.family.isQuiet
        run = Playthrough(store.family, stage: self); run.save = { f in store.family { $0 = f }; saved(f) }
        reel.speaking = { [weak self] in self?.now.isTalking == true ? Player.shared.mouth : 0 }
    }
    /// Nil is the first visit. `done` runs when it's over, with whether they want to see everything they can do. It doesn't run when they leave.
    func start(_ s: Situation?, done: @escaping (Bool) -> Void) {
        guard work == nil else { return }
        FilmStock.shared?.prepare(Set((s ?? Situations.shared.first).pics.values).sorted()); Player.shared.isDiscreet = isMuted
        Task { await Listener.shared.wake() } // it takes a moment to open
        let first = (s ?? Situations.shared.first).picture(.rest)
        work = Task { do { await FilmStock.shared?.load(first) // whoever they're about to meet is there before the words are
            try Task.checkCancellation(); var all = false; if let s { all = try await run.play(s) } else { try await run.visit() }; if !now.isLeft { close(); done(all) } } catch { close() } }
    }
    func leave() { now.isLeft = true; work?.cancel(); fail?(); ears.stop(); close() }
    private func close() { isOver = true; finding.stop(); Player.shared.stop(); Player.shared.isDiscreet = false }
    func comeBack() { now.isGone = false; if panel == .camera, finding.found == nil { finding.look() } }
    /// The app went to the background. The microphone waits until they say that they're back.
    func rest() { now.isGone = true; now.isCut = true; now.isHeld = true; finding.stop(); if case .listening = panel { now.isSwitched = true; ears.stop() } }
    /// Nothing goes on while they're somewhere else.
    private func here() async throws { while now.isGone { try await Task.sleep(for: .milliseconds(200)) }; try Task.checkCancellation() }

    // MARK: what the scene asks for

    func look(_ picture: String, zoom: Double) { reel.look(picture, zoom: zoom) }
    func away(_ a: Bool) { isAway = a; isTheirTurn = false }
    func show(_ p: Page) { page = p; panel = .none } // never animated: see `comes`
    func choose(_ p: Page, _ o: [Option]) async throws -> String { try await ask(.choose(o), p) }
    func speak(_ line: String, _ r: Voices.Role, slowly: Bool) async throws {
        try Task.checkCancellation(); let isTheirs = r != .you && r != .passenger; now.isTalking = isTheirs; defer { now.isTalking = false }
        // a line that was cut off, because they left the app or tapped "I can't talk now", is said again: nobody can be asked about something they didn't get to hear
        for _ in 0..<4 { try await here(); now.isCut = false; await Player.shared.say(line, as: r, slowly: slowly, way: isTheirs ? .near : .beside); if !now.isCut { break }; try await pause(0.4) }
        try await pause(0.12)
    }
    func turn() { isTheirTurn = true; Player.shared.knock(.turn); UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    func quiet(_ q: Bool) { isMuted = q; Player.shared.isDiscreet = q }
    func pause(_ s: Double) async throws { try await Task.sleep(for: .seconds(isFast ? min(s, 0.03) : s)); try Task.checkCancellation() }
    func who(is them: Situation.Who) async throws -> Relation { _ = try await ask(.who(them), Page()); return now.kin }
    func find(_ p: Page) async throws -> Sight? {
        finding.start { [weak self] in self?.press("found") }; defer { finding.stop() }
        guard try await ask(.camera, p) == "found" else { return nil }
        try await pause(0.9); return finding.found
    }

    /// Said aloud, or put together silently. Switching between the two starts it over.
    func answer(_ m: Moment) async throws -> Caught {
        while true {
            try await here(); now.isSwitched = false; now.isOut = false; var p = m.page; if !notice.isEmpty { p.text = notice }
            if isMuted {
                put = []; let a = try await ask(.build(m), p); if a == "out" { return .out }; guard a == "sent" else { continue }
                notice = ""; guard let id = m.reads(put.map { m.tiles[$0][0] }) else { try await pause(0.4); return .other }
                try await speak(run.sound(of: id), .you, slowly: false); return .line(id, isBuilt: true)
            }
            if let stand { page = p; panel = .listening(m); return await stand(m) }
            if now.isHeld || AVAudioApplication.shared.recordPermission != .granted { let a = try await ask(.say(m), p); if a == "out" { return .out }; guard a == "go" else { continue } }
            now.isHeld = false; page = p; panel = .listening(m)
            Player.shared.pauseForListening(); let r = await ears.hear(m); Player.shared.resume()
            try Task.checkCancellation()
            if now.isOut { return .out }
            if now.wantsWhisper { now.wantsWhisper = false; if let t = m.tip { try await speak(t.sound, .passenger, slowly: true) }; continue }
            if now.isSwitched { continue }
            // a call that comes in takes the microphone away for a moment, so once is no reason to give up on it
            if r == nil, AVAudioApplication.shared.recordPermission != .denied, now.misses == 0 { now.misses = 1; now.isHeld = true; notice = "The microphone was busy for a moment."; continue }
            guard let r else { quiet(true); notice = AVAudioApplication.shared.recordPermission == .denied ? "The microphone is off for this app, so you answer silently. You can turn it on in Settings." : "The microphone doesn't answer, so you answer silently."; continue }
            now.misses = 0; notice = ""; return r
        }
    }

    // MARK: what the learner does

    func press(_ id: String) { if id == "out", case .listening = panel { now.isOut = true; ears.stop() } else { answer?(id) } }
    /// "I can't talk now" works at any moment.
    func toggleMute() { now.isCut = true; quiet(!isMuted); run.answersSilently(isMuted); notice = ""; now.isSwitched = true; ears.stop(); switch panel { case .say, .build: answer?("switched"); default: break } }
    /// Hears the whispered line once more. Never while the microphone is open, or it would hear the whisper.
    func whisper(_ m: Moment) {
        if case .listening = panel { now.wantsWhisper = true; ears.stop() } else if let t = m.tip { Task { try? await speak(t.sound, .passenger, slowly: true) } }
    }
    func place(_ i: Int) { if !put.contains(i) { put.append(i); Player.shared.knock(.fits(put.count)) } }
    func takeBack() { _ = put.popLast() }
    func met(_ k: Relation) { now.kin = k; answer?("met") }

    private func ask(_ p: Panel, _ on: Page) async throws -> String {
        try Task.checkCancellation(); defer { answer = nil; fail = nil }
        return try await withCheckedThrowingContinuation { c in
            var waiting = true
            answer = { v in guard waiting else { return }; waiting = false; c.resume(returning: v) }
            fail = { guard waiting else { return }; waiting = false; c.resume(throwing: CancellationError()) }
            page = on; panel = p; if p != .camera { AccessibilityNotification.ScreenChanged().post() } // VoiceOver starts reading at the top of what's new
        }
    }
}

/// The camera inside a scene: it looks until two looks in a row agree on something with a Nepali word.
@MainActor @Observable final class Finding {
    let camera = Camera()
    private(set) var found: Sight?
    @ObservationIgnored private var last: Sight?
    @ObservationIgnored private var tell: () -> Void = {}
    func start(_ t: @escaping () -> Void) {
        found = nil; tell = t; look()
    }
    func look() {
        last = nil; let gate = Gate()
        Task { await camera.start(film: false) { [weak self] frame in
            guard gate.enter() else { return }
            let f = Frame(picture: frame)
            Task { let s = await Spotter.name(f.picture); gate.leave(); await self?.saw(s) }
        } }
    }
    func stop() { camera.stop() }
    func saw(_ s: Sight?) {
        guard found == nil else { return }; defer { last = s }
        if let s, s == last { withAnimation { found = s }; UINotificationFeedbackGenerator().notificationOccurred(.success); tell() }
    }
}
