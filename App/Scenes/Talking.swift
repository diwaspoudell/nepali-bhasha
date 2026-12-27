import AVFoundation
import NepaliCore
import SwiftUI

/// A talk that nobody wrote beforehand, on the screen.
@MainActor @Observable final class Talking: Identifiable {
    enum State: Equatable { case waking, speaking, listening, thinking, waiting(String), stuck(String) }
    let place: Place
    private(set) var state = State.waking
    /// What they said last. Its meaning stands there once it's asked for, or always for a beginner.
    private(set) var line: Line?
    var isMeant: Bool
    /// What the listening made of the learner's last words, so that they see when it went wrong.
    private(set) var heard = ""
    private(set) var isOff = false
    let reel = Reel(), ears = Microphone()
    private let talk: FreeTalk, mind: any Mind, kin: [String: Relation]
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var typed: String?
    @ObservationIgnored private var isTalking = false
    @ObservationIgnored private var isHeld = false
    /// A test run answers by itself.
    @ObservationIgnored var stand: (() async -> String?)?
    var records: [Record] { talk.records }
    /// What they began with.
    var first: String? { talk.turns.first?.text }

    init(_ p: Place, isNew: Bool, kin: [String: Relation] = [:], mind: any Mind = Talker.shared) {
        self.kin = kin;
        place = p; self.mind = mind; isMeant = isNew; talk = FreeTalk(p, level: isNew ? "beginner" : "", home: Remembered.home, mind: mind)
        reel.speaking = { [weak self] in self?.isTalking == true ? Player.shared.mouth : 0 }
    }
    func start() {
        guard work == nil else { return }
        FilmStock.shared?.prepare([place.picture]); reel.look(place.picture, zoom: 1.02)
        work = Task {
            do {
                await Remembered.work?.value; var h = Remembered.home
                for (v, who) in [("mother", "aama"), ("father", "buwa")] { h.bonds[who] = kin[v]?.who; h.calls[who] = kin[v]?.callword()?.ne }
                talk.remind(h)
                if let t = mind as? Talker { async let a: Void = t.wake(); async let b = Listener.shared.wake(); _ = await b; try await a }
                let l = try await talk.begin(); Remembered.home = talk.home; try await say(l)
                while !Task.isCancelled { try await turn() }
            } catch is CancellationError {} catch { print("the talk stopped: \(error)"); state = .stuck(mind is Talker && !Supplies.isHere ? "What this talk needs isn't on this iPhone any more." : "The model didn't open. Closing other apps often helps, because it needs a lot of room.") }
        }
    }
    /// An answer to what was heard, perhaps before it's sure that this was all they wanted to say. Its first sentence waits until that's sure.
    private final class Answer { let to: String; var first: Line?, work: Task<FreeTalk.Reply, any Error>?; init(_ t: String) { to = t } }
    @ObservationIgnored private var guess: Answer?
    @ObservationIgnored private var heardAt = ContinuousClock.now
    @ObservationIgnored private var sounded: Int?
    @ObservationIgnored private var saying: Task<Void, any Error>?
    @ObservationIgnored private var isSure = false

    /// They paused for a moment: think of an answer already.
    private func think(_ t: String) {
        guard guess?.to != t else { return }; let old = guess, a = Answer(t); guess = a
        a.work = Task { old?.work?.cancel(); _ = try? await old?.work?.value; try Task.checkCancellation(); return try await talk.answer(t) { l in a.first = l; if isSure, guess === a { begin(l) } } }
    }
    /// The first sentence is spoken while the rest is still being written.
    private func begin(_ l: Line) { guard saying == nil else { return }; saying = Task { try await say(l) } }

    private func turn() async throws {
        isSure = false; guess = nil; saying = nil; sounded = nil
        guard let said = try await listen(), !said.isEmpty else { guess?.work?.cancel(); _ = try? await guess?.work?.value; return }
        heard = said; state = .thinking; isOff = false; Player.shared.resume(); heardAt = .now; think(said); isSure = true
        guard let a = guess, let work = a.work else { return }; if let l = a.first { begin(l) }
        do {
            let r = try await withTaskCancellationHandler { try await work.value } onCancel: { work.cancel() }
            if let first = a.first {
                begin(first); try await saying?.value; line = r.line
                let rest = r.line.ne.dropFirst(first.ne.count).trimmingCharacters(in: .whitespaces); if !rest.isEmpty { try await say(Line(ne: rest, ro: "", en: ""), shows: false) }
            } else { try await say(r.line) }
            talk.waited(sound: sounded ?? 0, pause: ears.pause.map { Int($0 * 1000) }); try await talk.tidy()
        } catch let e as FreeTalk.Trouble { _ = e; saying?.cancel(); state = .waiting("I lost the thread there. Say it again, or in other words.") }
    }
    /// The learner's own words, spoken or typed. Nil when it goes round again.
    private func listen() async throws -> String? {
        if let t = typed { typed = nil; return t }
        if case .waiting = state { while case .waiting = state { try await Task.sleep(for: .milliseconds(120)) }; if let t = typed { typed = nil; return t } }
        if let stand { state = .listening; return await stand() }
        state = .listening; Player.shared.pauseForListening(); let w = await ears.words { [weak self] t in self?.think(t) }; Player.shared.resume(); try Task.checkCancellation()
        if let t = typed { typed = nil; return t }
        if isHeld { isHeld = false; state = .waiting(""); return nil }
        guard let w else { state = .waiting(AVAudioApplication.shared.recordPermission == .denied ? "The microphone is off for this app. You can type, or turn it on in Settings." : "The microphone was busy for a moment."); return nil }
        if w.isEmpty { talk.mark(.silent); state = .waiting("Take your time.") }
        return w
    }
    private func say(_ l: Line, slowly: Bool = false, shows: Bool = true) async throws {
        if shows { line = l }; state = .speaking; isTalking = true; defer { isTalking = false }
        let role: Voices.Role = place.person == "buwa" ? .father : .mother
        if !slowly, Player.shared.has(l.ne, as: role) { begun(); await Player.shared.say(l.ne, as: role) }
        else if let v = await Speaker.shared.say(l.ne, as: role, slowly: slowly) { begun(); await Player.shared.say(v.sound, rate: v.rate) }
        try Task.checkCancellation(); try await Task.sleep(for: .milliseconds(150))
    }

    private func begun() { if sounded == nil { sounded = Int((ContinuousClock.now - heardAt) / .milliseconds(1)) } }

    // MARK: what the learner does

    func goOn() { state = .listening }
    /// Typed: Nepali or English, also "How do I say …?"
    func send(_ t: String) { let t = t.trimmingCharacters(in: .whitespacesAndNewlines); guard !t.isEmpty else { return }; typed = t; if case .waiting = state { state = .listening } else { ears.stop() } }
    func simpler() { isMeant = true; send("बुझिनँ") }
    func hold() { if state == .listening { isHeld = true; ears.stop() } }
    func again() { guard state == .listening || isWaiting, let line else { return }; hold(); Task { try? await Task.sleep(for: .milliseconds(250)); try? await say(line, slowly: true); state = .waiting("") ; goOn() } }
    private var isWaiting: Bool { if case .waiting = state { true } else { false } }
    /// This reply wasn't something a person would say.
    func off() { isOff = true; talk.mark(.thatsOff) }
    func leave() { work?.cancel(); guess?.work?.cancel(); saying?.cancel(); ears.stop(); Player.shared.stop(); Player.shared.resume(); guard !talk.records.isEmpty else { return }; Kept.add(talk)
        // What stays with them is worked out once the learner is out of the talk. Until then nobody else opens one. If the app is closed before, it's done at the start of the next talk.
        let talk = talk, was = guess?.work; Remembered.home = talk.close()
        Remembered.work = Task { _ = try? await was?.value; do { Remembered.home = try await talk.remember() } catch { print("not remembered yet: \(error)") }; Remembered.work = nil }
    }
}

struct TalkingView: View {
    let talking: Talking, leave: () -> Void
    @State private var isTyping = false
    @State private var text = ""
    @FocusState private var isWriting: Bool
    @Environment(\.scenePhase) private var phase

    var body: some View {
        GeometryReader { g in
            let short = g.size.height < 640
            ZStack(alignment: .bottom) {
                FilmView(reel: talking.reel).overlay(Color.black.opacity(talking.line == nil ? 0.4 : 0)).ignoresSafeArea().accessibilityHidden(true)
                VStack {
                    HStack {
                        Button(action: leave) { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 44, height: 44).background(.ultraThinMaterial, in: .circle) }.accessibilityLabel("Leave")
                        Spacer(minLength: 8)
                    }.padding(.horizontal, 14).padding(.top, g.safeAreaInsets.top < 20 ? 14 : 0)
                    Spacer(minLength: 0)
                }
                ViewThatFits(in: .vertical) { low(short); ScrollView { low(short) }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }
                    .frame(maxHeight: g.size.height * 0.86, alignment: .bottom).background(alignment: .bottom) { Shade() }
            }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).statusBarHidden().background(Color("Night"))
        .onChange(of: phase) { _, p in if p == .background { talking.hold() } }
    }

    @ViewBuilder private func low(_ short: Bool) -> some View {
        VStack(alignment: .leading, spacing: short ? 10 : 14) {
            if let l = talking.line {
                if !talking.heard.isEmpty { Text(talking.heard.mixed(nepali: 18)).font(.callout).opacity(0.85).lineLimit(2).accessibilityLabel("I heard: \(talking.heard)") }
                VStack(alignment: .leading, spacing: 2) {
                    Text(l.ne).font(.nepali(short ? 28 : 33)).fixedSize(horizontal: false, vertical: true)
                    Text(l.ro).font(.callout).opacity(0.92).fixedSize(horizontal: false, vertical: true)
                    if talking.isMeant { Text(l.en).font(.callout).opacity(0.92).fixedSize(horizontal: false, vertical: true) }
                }.accessibilityElement(children: .combine).id(l.ne).transition(.comes)
            } else {
                Text(talking.place.title).font(.largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Text(talking.place.where_).opacity(0.9).fixedSize(horizontal: false, vertical: true)
            }
            Text(talking.place.goal).font(talking.line == nil ? .title3.weight(.semibold) : .footnote).opacity(talking.line == nil ? 1 : 0.85).fixedSize(horizontal: false, vertical: true)
            status
            if talking.line != nil { if isTyping { typing } else { helps } }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 12)
    }
    @ViewBuilder private var status: some View {
        switch talking.state {
        case .waking: HStack(spacing: 12) { ProgressView(); Text("One moment. The first time takes longer.").font(.callout) }.frame(minHeight: 44)
        case .stuck(let why): Text(why).fixedSize(horizontal: false, vertical: true); Button("Leave", action: leave).buttonStyle(BigButton())
        case .waiting(let why): if !why.isEmpty { Text(why).font(.callout).fixedSize(horizontal: false, vertical: true) }; Button { talking.goOn() } label: { Label("Talk", systemImage: "mic.fill") }.buttonStyle(BigButton())
        case .speaking, .thinking: HangingLine().opacity(0.35)
        case .listening: HangingLine(level: talking.ears.level).accessibilityElement().accessibilityLabel("Listening. Say anything.")
        }
    }
    private var helps: some View {
        Flow(spacing: 9) {
            Button("I didn't get that") { talking.simpler() }.buttonStyle(Chip())
            Button("Hear it slowly") { talking.again() }.buttonStyle(Chip())
            if !talking.isMeant { Button("What does it mean?") { talking.isMeant = true }.buttonStyle(Chip()) }
            Button("How do I say…") { talking.hold(); isTyping = true; isWriting = true }.buttonStyle(Chip())
            Button(talking.isOff ? "Noted" : "That sounds off") { talking.off() }.buttonStyle(Chip(quiet: true)).disabled(talking.isOff)
        }
    }
    private var typing: some View {
        HStack(spacing: 10) {
            TextField("English or Nepali", text: $text).focused($isWriting).submitLabel(.send).onSubmit(send).textInputAutocapitalization(.sentences).padding(.horizontal, 16).frame(minHeight: 48).background(Color.cream.opacity(0.15), in: .capsule)
            Button(text.isEmpty ? "Close" : "Ask", action: send).font(.body.weight(.semibold)).frame(minWidth: 52, minHeight: 44)
        }
    }
    private func send() {
        isTyping = false; isWriting = false; let t = text; text = ""; guard !t.isEmpty else { return talking.goOn() }
        let isNepali = t.unicodeScalars.contains { (0x900...0x97F).contains($0.value) }, l = t.lowercased()
        talking.send(isNepali || l.contains("how do") || l.hasSuffix("?") ? t : "How do you say \"\(t)\"?")
    }
}

/// What the family remembers of the learner, on this iPhone. The learner can wipe it on the You page.
@MainActor enum Remembered {
    static var work: Task<Void, Never>?
    private static let file = URL.applicationSupportDirectory.appending(path: "home.json")
    static var home: Household {
        get { (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Household.self, from: $0) } ?? Household() }
        set { try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(newValue).write(to: file, options: .atomic) }
    }
}

/// The talks of this iPhone, as text. The newest forty.
enum Kept {
    struct Talk: Codable { var app: String, model: String, prompt: String, person: String, goal: String, level: String, turns: [Record], sent: Bool }
    private static let file = URL.applicationSupportDirectory.appending(path: "talks.json")
    #if DEBUG
    static func put(_ d: Data) { try? d.write(to: file) }
    #endif
    static var all: [Talk] { (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([Talk].self, from: $0) } ?? [] }
    @MainActor static func add(_ t: FreeTalk) {
        let app = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        let new = Talk(app: app, model: "gemma-4-E4B", prompt: TalkRules.shared.version, person: t.place.person, goal: t.place.goal, level: t.level, turns: t.records, sent: false)
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(Array(([new] + all).prefix(40))).write(to: file, options: .atomic)
    }
}

/// Asks before 3.6 GB come in, and shows how far they are.
struct GettingReady: View {
    let on: () -> Void, back: () -> Void
    private var s: Supplies { .shared }
    @State private var reel = Reel()
    var body: some View {
        ZStack(alignment: .bottom) {
            FilmView(reel: reel).overlay(Color.black.opacity(0.45)).ignoresSafeArea().accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 14) {
                Text("Just talk").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
                Text("Say whatever you like. They answer what you said, remember it, and help you when you're stuck. The model that makes up their answers runs on this iPhone, so it has to come here first: 3.6 GB, over Wi-Fi.").fixedSize(horizontal: false, vertical: true)
                Text("It can say something odd. Tap \u{201C}That sounds off\u{201D} when it does.").font(.footnote).opacity(0.88).fixedSize(horizontal: false, vertical: true)
                switch s.state {
                case .missing: Button("Get it") { s.fetch() }.buttonStyle(BigButton())
                case .coming(let f): ProgressView(value: f).accessibilityLabel("On its way"); Text("\(Int(f * 100)) percent. Keep the app open.").font(.footnote).monospacedDigit(); Button("Stop") { s.stop() }.buttonStyle(BigButton(quiet: true))
                case .checking: HStack(spacing: 12) { ProgressView(); Text("Checking what came in").font(.callout) }.frame(minHeight: 54)
                case .stopped(let why): Text(why).fixedSize(horizontal: false, vertical: true); Button("Try again") { s.fetch() }.buttonStyle(BigButton())
                case .ready: Button("Go in", action: on).buttonStyle(BigButton())
                }
                Button("Back", action: back).font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
            }.padding(.horizontal, 22).padding(.bottom, 12).background(alignment: .bottom) { Shade() }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).background(Color("Night")).onAppear { reel.look("v-tea", zoom: 1.06) }
    }
}
