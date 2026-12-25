import AVFoundation
import NepaliCore
import SwiftUI

/// One family call on the screen: what the rules in `FamilyCall` ask for becomes something to see, hear and do.
@MainActor @Observable final class Calling: CallStage, Identifiable {
    enum Panel: Equatable { case none, choose([CallChoice]), say(YourTurn), listening(YourTurn), build(YourTurn), meet }
    struct Word: Equatable { var ne: String, ro: String, isKnown: Bool }
    private(set) var text = CallText(), panel = Panel.none
    /// What came out of the phone on the table, the newest last.
    private(set) var over: [[Word]] = [], lit = 0
    private(set) var isAway = true, isRinging = false, isHeld = false, isMuted = false
    /// Why they're on mute although they didn't ask for it.
    private(set) var notice = ""
    private(set) var put: [Int] = []
    let reel = Reel(), ears = Microphone()
    @ObservationIgnored private(set) var call: FamilyCall!
    @ObservationIgnored private let store: Store
    @ObservationIgnored private var answer: ((String) -> Void)?, fail: (() -> Void)?, work: Task<Void, Never>?, ringing: Task<Void, Never>?
    @ObservationIgnored private var isTalking = false, isSwitched = false, wantsWhisper = false, isLeft = false
    /// A test run answers by itself, and doesn't wait as long.
    @ObservationIgnored var stand: ((YourTurn) async -> CallHeard)?
    @ObservationIgnored var isFast = false

    init(store: Store, isStraightOn: Bool = false) {
        self.store = store
        call = FamilyCall(store.family, stage: self, isStraightOn: isStraightOn); call.save = { f in store.family { $0 = f } }
        reel.speaking = { [weak self] in self?.isTalking == true ? Player.shared.mouth : 0 }
    }
    private var isMan: Bool { call.n > 1 && Course.shared.relative(store.family.wish.lead?.who).face == "man" }
    private var voice: Voices.Role { isMan ? .father : .mother }

    /// `done` runs when the call is over, with whether they want the next one straight away. It doesn't run when they leave.
    func start(_ done: @escaping (Bool) -> Void) {
        guard work == nil else { return }
        FilmStock.shared?.prepare(Place.line(man: isMan).pictures); Task { await Listener.shared.wake() } // it takes a moment to open
        work = Task { do { let more = try await call.run(); if !isLeft { close(); done(more) } } catch { close() } }
    }
    func leave() { isLeft = true; work?.cancel(); fail?(); ears.stop(); close() }
    private func close() { ring(false); Player.shared.stop(); Player.shared.setting(nil); Player.shared.isDiscreet = false }

    // MARK: what the rules ask for

    func look(_ p: CallPicture) {
        switch p {
        case .table: isAway = true; reel.fade(to: .table)
        case .face(let pose): isAway = false; reel.fade(to: .line(man: isMan), pose)
        }
    }
    func show(_ t: CallText) { over = isAway ? over : []; withAnimation(.easeOut(duration: 0.3)) { text = t; panel = .none } }
    func speak(_ line: String, _ v: CallVoice, _ w: CallWay, slowly: Bool) async throws {
        try Task.checkCancellation(); isTalking = v == .them && w == .near; defer { isTalking = false }
        await Player.shared.say(line, as: v == .them ? voice : v == .you ? .you : .passenger, slowly: slowly, way: w)
        try await pause(0.12)
    }
    func overhear(_ lines: [(voice: CallVoice, line: String)], known: Set<String>) async throws {
        over = []
        for l in lines {
            let role = l.voice == .them ? voice : .passenger, sounds = Dictionary(Mine.allCases.flatMap { Item.words($0.line(nil).ne, $0.line(nil).ro).map { ($0[0], $0[1]) } }, uniquingKeysWith: { a, _ in a })
            let words = Item.words(l.line, l.line).map { Word(ne: $0[0], ro: sounds[$0[0]] ?? "", isKnown: known.contains($0[0])) }, long = Player.shared.length(of: l.line, as: role)
            withAnimation(.easeOut(duration: 0.3)) { over = over.suffix(2) + [words]; lit = 0 }
            let lighting = Task { for i in words.indices { withAnimation(.easeOut(duration: 0.25)) { lit = i + 1 }; try? await Task.sleep(for: .seconds(long / Double(words.count))) } }
            try await speak(l.line, l.voice, .far, slowly: false); lighting.cancel(); lit = words.count; try await pause(0.14)
        }
    }
    func room(_ isOn: Bool) { Player.shared.setting(isOn ? .home : nil) }
    func ring(_ isOn: Bool) {
        isRinging = isOn; ringing?.cancel(); ringing = nil; guard isOn else { return }
        ringing = Task { while !Task.isCancelled { Player.shared.knock(.ring); UINotificationFeedbackGenerator().notificationOccurred(.warning); try? await Task.sleep(for: .seconds(3)) } }
    }
    func turn() async throws {
        over = []; text = CallText(); panel = .none; Player.shared.setting(nil); Player.shared.knock(.turn); UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        look(.face(.rest)); try await pause(0.75)
    }
    func hold(_ isOn: Bool) { withAnimation { isHeld = isOn }; if !isOn { notice = "" } }
    func pause(_ s: Double) async throws { try await Task.sleep(for: .seconds(isFast ? min(s, 0.03) : s)); try Task.checkCancellation() }
    func choose(_ t: CallText, _ o: [CallChoice]) async throws -> String {
        let a = try await ask(.choose(o), t)
        if a == "mute" { mute(true) } else if a == "up" { mute(false) }
        return a
    }
    func meet() async throws -> Family { over = []; _ = try await ask(.meet, CallText()); return store.family }

    /// Their side of one turn: said aloud, or put together while on mute. Switching between the two starts it over.
    func yours(_ y: YourTurn) async throws -> CallHeard {
        while true {
            try Task.checkCancellation(); isSwitched = false; var y = y; if !notice.isEmpty { y.head.small = notice }
            if isMuted {
                put = []
                guard try await ask(.build(y), y.head) == "sent" else { continue }
                let h = FamilyCall.reads(put.map { y.tiles[$0][0] }, call.word); notice = ""
                if case .line(let m) = h { try await speak(m.sound(call.word), .you, .beside, slowly: false) } else { try await pause(0.4) }
                return h
            }
            if let stand { withAnimation { text = y.head; panel = .listening(y) }; return await stand(y) }
            if y.isHeld || AVAudioApplication.shared.recordPermission != .granted { guard try await ask(.say(y), y.head) == "go" else { continue } }
            withAnimation(.easeOut(duration: 0.3)) { text = y.head; panel = .listening(y) }
            Player.shared.pauseForListening(); let r = await ears.hear(y.line.ne, among: FamilyCall.lines(call.word)); Player.shared.resume()
            try Task.checkCancellation()
            if wantsWhisper { wantsWhisper = false; try await speak(y.sound, .beside, .beside, slowly: true); continue }
            if isSwitched { continue }
            guard let r else { mute(true); notice = AVAudioApplication.shared.recordPermission == .denied ? "The microphone is off for this app, so you're on mute. You can turn it on in Settings." : "The microphone doesn't answer, so you're on mute."; continue }
            return FamilyCall.reads(r, wanted: y.want, call.word)
        }
    }

    // MARK: what the learner does

    func press(_ id: String) { answer?(id) }
    /// "I can't talk now" works at any moment of the call.
    func toggleMute() { mute(!isMuted); notice = ""; isSwitched = true; ears.stop(); switch panel { case .say, .build: answer?("switched"); default: break } }
    private func mute(_ on: Bool) { isMuted = on; Player.shared.isDiscreet = on }
    /// Hears the whispered line once more. Never while the microphone is open, or it would hear the whisper.
    func whisper(_ y: YourTurn) {
        if case .listening = panel { wantsWhisper = true; ears.stop() } else { Task { try? await speak(y.sound, .beside, .beside, slowly: true) } }
    }
    func place(_ i: Int) { if !put.contains(i) { put.append(i); Player.shared.knock(.fits(put.count)) } }
    func takeBack() { _ = put.popLast() }
    func met(_ who: String?, _ word: String) { store.family { f in if let who { f.change { $0.people = []; $0.pick(who, in: .people) } }; f.callword = word }; answer?("met") }

    private func ask(_ p: Panel, _ t: CallText) async throws -> String {
        try Task.checkCancellation(); defer { answer = nil; fail = nil }
        return try await withCheckedThrowingContinuation { c in
            var waiting = true
            answer = { v in guard waiting else { return }; waiting = false; c.resume(returning: v) }
            fail = { guard waiting else { return }; waiting = false; c.resume(throwing: CancellationError()) }
            withAnimation(.easeOut(duration: 0.3)) { text = t; panel = p }
        }
    }
}
