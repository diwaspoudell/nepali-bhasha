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
    /// The line on the screen answers "How do I say …?".
    private(set) var isLesson = false
    /// How the learner's last line is usually said, from the checked lines.
    private(set) var better: Line?
    /// For somebody who's stuck: a line or two to hear and to say. The talk goes on without them.
    private(set) var offers: [Line] = []
    /// What the listening made of the learner's last words, so that they see when it went wrong.
    private(set) var heard = ""
    private(set) var isOff = false
    /// The answer takes longer than usual.
    private(set) var isSlow = false
    let reel = Reel(), ears = Microphone()
    private let talk: FreeTalk, mind: any Mind, kin: [String: Relation], wants: [String]
    @ObservationIgnored private var work: Task<Void, Never>?
    @ObservationIgnored private var typed: String?
    @ObservationIgnored private var isTalking = false
    /// What a button said for the learner.
    @ObservationIgnored private var byButton: String?
    @ObservationIgnored private var isHeld = false
    /// A test run answers by itself.
    @ObservationIgnored var stand: (() async -> String?)?
    var records: [Record] { talk.records }
    /// What they began with.
    var first: String? { talk.turns.first?.text }

    init(_ p: Place, speaks: Speaks, kin: [String: Relation] = [:], wants: [String] = [], mind: any Mind = Talker.shared) {
        self.kin = kin; self.wants = wants
        place = p; self.mind = mind; isMeant = speaks != .well; talk = FreeTalk(p, level: speaks == .new ? "beginner" : "", home: Remembered.home, wants: wants, mind: mind)
        reel.speaking = { [weak self] in self?.isTalking == true ? Player.shared.mouth : 0 }
    }
    func start() {
        guard work == nil else { return }; if !isOpen { isOpen = true; Remembered.talks += 1 }
        FilmStock.shared?.prepare([place.picture]); reel.look(place.picture, zoom: 1.02); work = Task { await run() }
    }
    private func run() async {
        // Whatever is still being worked out from before gets to its next stop, and then the model belongs to this talk alone, until it's left.
        let busy = Remembered.work; busy?.cancel(); var h = Remembered.home
        for (v, who) in [("mother", "aama"), ("father", "buwa")] { h.bonds[who] = kin[v]?.who; h.calls[who] = kin[v]?.callword()?.ne }
        talk.remind(h)
        do {
            // They speak at once, and the model opens and reads the talk behind that.
            let begun = talk.beginAtOnce(); Openings.note(begun == nil ? "a talk goes on" : "a talk began at once"); Remembered.home = talk.home
            settling = Task { await busy?.value; try await opens(); try await talk.settle(); Openings.note("the talk is read") }
            if let l = begun ?? talk.lastLine { try await say(l) }
            while !Task.isCancelled { try await turn() }
        } catch {
            guard !Task.isCancelled, !(error is CancellationError) else { return }
            Openings.note("the talk stopped: \(error)"); state = .stuck(Self.why(error, needsModel: mind is Talker))
        }
    }
    /// What the screen says. "The model didn't open" stands there only when it didn't.
    static func why(_ e: any Error, needsModel: Bool) -> String {
        if needsModel, !Supplies.isHere { return "What this talk needs isn't on this iPhone any more." }
        if case .didntOpen? = e as? Talker.Trouble { return "The model didn't open. Closing other apps often helps, because it needs a lot of room." }
        return "The talk broke off here. Try again, and it goes on where you were."
    }
    /// The biggest one first, by itself.
    private func opens() async throws { if let t = mind as? Talker { try await t.wake(); async let b = Listener.shared.wake(); async let c: Void = Senses.shared.wake(); async let d: Void = Sayer.shared.wake(); _ = await b; await c; try await d } }
    /// The model opens and reads while they already speak. The first answer waits for that.
    @ObservationIgnored private var settling: Task<Void, any Error>?
    @ObservationIgnored private var isOpen = false
    /// Once more, from where it was.
    func retry() { work?.cancel(); settling?.cancel(); guess?.work?.cancel(); let was = (work, settling, guess?.work); settling = nil; guess = nil; saying = nil; work = nil; state = .waking
        Remembered.next { await was.0?.value; _ = try? await was.1?.value; _ = try? await was.2?.value }; start()
    }
    /// An answer to what was heard, perhaps before it's sure that this was all they wanted to say. Its first sentence waits until that's sure.
    private final class Answer { let to: String; var first: Line?, work: Task<FreeTalk.Reply, any Error>?; init(_ t: String) { to = t } }
    @ObservationIgnored private var guess: Answer?
    @ObservationIgnored private var heardAt = ContinuousClock.now
    @ObservationIgnored private var sounded: Int?
    @ObservationIgnored private var saying: Task<Void, any Error>?
    @ObservationIgnored private var isSure = false

    /// They paused for a moment: think of an answer already.
    func think(_ t: String) {
        guard guess?.to != t else { return }; let old = guess, a = Answer(t), tapped = t == byButton; guess = a
        a.work = Task { old?.work?.cancel(); if (try? await old?.work?.value) != nil { talk.takeBack() }; try Task.checkCancellation(); if let settling { do { try await settling.value } catch { try Task.checkCancellation(); Openings.note("it wasn't read: \(error)") } }; return try await talk.answer(t, isTapped: tapped) { l in a.first = l; if isSure, guess === a { begin(l) } } }
    }
    /// The first sentence is spoken while the rest is still being written.
    private func begin(_ l: Line) { guard saying == nil else { return }; saying = Task { try await say(l) } }

    private func turn() async throws {
        isSure = false; guess = nil; saying = nil; sounded = nil
        guard let said = try await listen(), !said.isEmpty else { guess?.work?.cancel(); if (try? await guess?.work?.value) != nil { talk.takeBack() }; return }
        heard = said; offers = []; state = .thinking; isOff = false; isLesson = false; better = nil; Player.shared.resume(); heardAt = .now; think(said); if said == byButton { byButton = nil }; isSure = true
        guard var a = guess else { return }; if let l = a.first { begin(l) }
        do {
            var r: FreeTalk.Reply
            do { r = try await written(a) } catch let e where !(e is CancellationError) && !(e is FreeTalk.Trouble) && !Task.isCancelled {
                // It was asked for twice already, in the same model. Once more in one that's opened afresh, before anybody is told that it broke off.
                Openings.note("an answer broke off: \(e)"); saying?.cancel(); try? await saying?.value; try Task.checkCancellation(); saying = nil; guess = nil; await (mind as? Talker)?.rest("to answer again")
                think(said); guard let b = guess else { throw e }; a = b; r = try await written(b)
            }
            isLesson = r.isLesson; better = r.better; offers = talk.offers()
            if let first = a.first {
                begin(first); try await saying?.value; line = r.line
                let rest = r.line.ne.dropFirst(first.ne.count).trimmingCharacters(in: .whitespaces); if !rest.isEmpty { try await say(Line(ne: rest, ro: "", en: ""), shows: false) }
            } else { try await say(r.line) }
            talk.waited(sound: sounded ?? 0, pause: ears.pause.map { Int($0 * 1000) }); try await talk.tidy()
        } catch let e as FreeTalk.Trouble { saying?.cancel(); if e == .unchecked { line = nil }; state = .waiting(e == .unchecked ? "I have no checked line for that yet, and I won't make one up. Ask it in other words, or just go on talking." : "I lost the thread there. Say it again, or in other words.") }
    }
    #if targetEnvironment(simulator)
    private static let tooLong = 900 // a Mac's processor needs minutes for a line
    #else
    private static let tooLong = 60
    #endif
    /// The whole answer. When it takes long the screen says so, and when it takes far too long it says what helps.
    private func written(_ a: Answer) async throws -> FreeTalk.Reply {
        guard let work = a.work else { throw CancellationError() }; isSlow = false
        let watch = Task { try await Task.sleep(for: .seconds(4)); isSlow = true; try await Task.sleep(for: .seconds(Self.tooLong)); if state == .thinking { Openings.note("no answer after a minute"); state = .stuck("There's still no answer after a minute. Close the app all the way, open it again and start the talk afresh.") } }
        defer { watch.cancel(); isSlow = false }
        return try await withTaskCancellationHandler { try await work.value } onCancel: { work.cancel() }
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
        if w.isEmpty { talk.mark(.silent); offers = talk.offers(); state = .waiting("Take your time.") }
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
    func simpler() { isMeant = true; byButton = "बुझिनँ"; send("बुझिनँ") }
    func hold() { if state == .listening { isHeld = true; ears.stop() } }
    func again() { guard state == .listening || isWaiting, let line else { return }; hold(); Task { try? await Task.sleep(for: .milliseconds(250)); try? await say(line, slowly: true); state = .waiting("") ; goOn() } }
    /// An offered line, spoken slowly. Saying it is up to the learner.
    func hear(_ l: Line) { guard state == .listening || isWaiting else { return }; hold(); Task { try? await Task.sleep(for: .milliseconds(250)); try? await say(l, slowly: true, shows: false); state = .waiting(""); goOn() } }
    private var isWaiting: Bool { if case .waiting = state { true } else { false } }
    /// This reply wasn't something a person would say.
    func off() { isOff = true; talk.mark(.thatsOff) }
    func leave() {
        guard isOpen else { return }; isOpen = false; Remembered.talks -= 1
        work?.cancel(); settling?.cancel(); guess?.work?.cancel(); saying?.cancel(); ears.stop(); Player.shared.stop(); Player.shared.resume()
        // What stays with them is worked out once the learner is out of the talk. Until then nobody else opens one. If the app is closed before, it's done at the start of the next talk.
        let talk = talk, was = (work, settling, guess?.work), mind = mind, wants = wants, hasWords = !talk.records.isEmpty; if hasWords { Kept.add(talk); Remembered.home = talk.close() }
        Remembered.next {
            await was.0?.value; _ = try? await was.1?.value; _ = try? await was.2?.value; guard !Task.isCancelled else { return }; await (mind as? Talker)?.end()
            if hasWords { do { let h = try await talk.remember(); try Task.checkCancellation(); Remembered.home = h } catch { print("not remembered yet: \(error)") } }
            await Remembered.ahead(talk.level, mind, wants)
        }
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
            if talking.line == nil, !talking.heard.isEmpty { Text(talking.heard.mixed(nepali: 18)).font(.callout).opacity(0.85).lineLimit(2).accessibilityLabel("I heard: \(talking.heard)") }
            else if let l = talking.line {
                if !talking.heard.isEmpty { Text(talking.heard.mixed(nepali: 18)).font(.callout).opacity(0.85).lineLimit(2).accessibilityLabel("I heard: \(talking.heard)") }
                if let b = talking.better { Text("Usually said: \(b.ne)".mixed(nepali: 18)).font(.callout).fixedSize(horizontal: false, vertical: true).accessibilityLabel("Usually said: \(b.ro)") }
                VStack(alignment: .leading, spacing: 2) {
                    Text(l.ne).font(.nepali(short ? 28 : 33)).fixedSize(horizontal: false, vertical: true)
                    Text(l.ro).font(.callout).opacity(0.92).fixedSize(horizontal: false, vertical: true)
                    if talking.isMeant || talking.isLesson { Text(l.en).font(.callout).opacity(0.92).fixedSize(horizontal: false, vertical: true) }
                }.accessibilityElement(children: .combine).id(l.ne).transition(.comes)
            } else {
                Text(talking.place.title).font(.largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Text(talking.place.where_).opacity(0.9).fixedSize(horizontal: false, vertical: true)
            }
            status
            if !talking.offers.isEmpty, !isTyping { offered }
            if talking.line != nil || !talking.heard.isEmpty { if isTyping { typing } else { helps } }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 12)
    }
    @ViewBuilder private var status: some View {
        switch talking.state {
        case .waking: HStack(spacing: 12) { ProgressView(); Text("One moment. The first time takes longer.").font(.callout) }.frame(minHeight: 44)
        case .stuck(let why): Text(why).fixedSize(horizontal: false, vertical: true); Button("Try again") { talking.retry() }.buttonStyle(BigButton()); Button("Leave", action: leave).buttonStyle(BigButton(quiet: true)); ShareLink("Send what happened", item: Openings.written).font(.callout).frame(minHeight: 44).accessibilityHint("A list of what was opened and when. No word of your talk is in it.")
        case .waiting(let why): if !why.isEmpty { Text(why).font(.callout).fixedSize(horizontal: false, vertical: true) }; Button { talking.goOn() } label: { Label("Talk", systemImage: "mic.fill") }.buttonStyle(BigButton())
        case .thinking where talking.isSlow: HStack(spacing: 12) { ProgressView(); Text("Still thinking. The first answer can take a little longer.").font(.callout).fixedSize(horizontal: false, vertical: true) }.frame(minHeight: 44)
        case .speaking, .thinking: HangingLine().opacity(0.35)
        case .listening: HangingLine(level: talking.ears.level).accessibilityElement().accessibilityLabel("Listening. Say anything.")
        }
    }
    private var offered: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("You could say").font(.footnote.weight(.semibold)).opacity(0.9)
            ForEach(talking.offers, id: \.ne) { l in
                Button { talking.hear(l) } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) { Text(l.ne).font(.nepali(20)); Text("\(l.ro) · \(l.en)").font(.footnote).opacity(0.92) }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0); Image(systemName: "speaker.wave.2").accessibilityHidden(true)
                    }.padding(.horizontal, 16).padding(.vertical, 9).frame(minHeight: 52).background(Color.cream.opacity(0.14), in: .rect(cornerRadius: 18)).contentShape(.rect(cornerRadius: 18))
                }.buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityHint("Says it slowly")
            }
        }
    }
    private var helps: some View {
        Flow(spacing: 9) {
            Button("I didn't get that") { talking.simpler() }.buttonStyle(Chip())
            Button("Hear it slowly") { talking.again() }.buttonStyle(Chip())
            if !talking.isMeant, !talking.isLesson { Button("What does it mean?") { talking.isMeant = true }.buttonStyle(Chip()) }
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
    /// What's being worked out while nobody talks. Only one thing at a time, and the next waits for the last.
    private(set) static var work: Task<Void, Never>?
    private static var n = 0
    static func next(_ f: @escaping @MainActor () async -> Void) { let was = work; was?.cancel(); n += 1; let me = n; work = Task { await was?.value; await f(); if me == n { work = nil } } }
    /// Talks that are open. While there's one, the model is its own: getting ready beside it took the model away in the middle, and the talk broke off.
    static var talks = 0
    private static let file = URL.applicationSupportDirectory.appending(path: "home.json")
    private static var now: Household? // read from the file once
    static var home: Household {
        get { if let now { return now }; let h = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Household.self, from: $0) }?.movedIn() ?? Household(); now = h; return h }
        set { now = newValue; try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(newValue).write(to: file, options: .atomic) }
    }
    /// While nobody talks, each of them thinks of what they'll say next time the learner comes. A tap ends it, and what's done so far is kept.
    static func thinkAhead(speaks level: String, wants: [String] = [], mind: any Mind = Talker.shared) {
        guard work == nil, talks == 0, !(mind is Talker) || Supplies.isHere else { return }; next { guard !Task.isCancelled else { return }; try? await (mind as? Talker)?.wake(); await ahead(level, mind, wants) }
    }
    static func ahead(_ level: String, _ mind: any Mind, _ wants: [String] = []) async {
        for p in TalkRules.shared.places where home.bonds[p.person] != nil && home.opening(p.person, level) == nil && !Task.isCancelled && talks == 0 {
            let was = home // the learner may have it forget something meanwhile, and that counts
            do {
                let t = FreeTalk(p, level: level, home: was, wants: wants, mind: mind), day = try await t.thinkOfTheDay(); if Task.isCancelled || talks > 0 || home != was { break }; home = day
                let h = try await t.thinkAhead(); if Task.isCancelled || talks > 0 || home != day { break }; home = h
            } catch { print("nothing thought of yet: \(error)"); break }
        }
        if talks == 0 { await (mind as? Talker)?.end() }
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
