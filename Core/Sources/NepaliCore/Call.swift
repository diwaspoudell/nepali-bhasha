import Foundation

/// How one family call went.
public struct CallRecord: Codable, Equatable, Sendable {
    /// Which call it was: 1 for the first.
    public var n: Int
    /// Tries that didn't come through, for each line that was theirs to say. At four, someone else said it.
    public var misses: [String: Int] = [:]
    /// Lines said at the first try with nobody whispering.
    public var alone: [String] = []
    public init(n: Int, misses: [String: Int] = [:], alone: [String] = []) { self.n = n; self.misses = misses; self.alone = alone }
    public var said: Int { misses.values.count { $0 < FamilyCall.tries } }
}

/// The learner's side of the calls. The raw value is the line's id in the course.
public enum Mine: String, CaseIterable, Sendable {
    case namaste, fine = "sanchai_a", how = "sanchai_q", ate = "khae", bye
    var plain: Line {
        switch self {
        case .namaste: Line(ne: "नमस्ते।", ro: "namaste", en: "Hello")
        case .fine: Line(ne: "सन्चै छु।", ro: "sanchai chhu", en: "I'm well")
        case .how: Line(ne: "सन्चै हुनुहुन्छ?", ro: "sanchai hunuhunchha?", en: "Are you well?")
        case .ate: Line(ne: "खाएँ।", ro: "khāẽ", en: "Yes, I've eaten")
        case .bye: Line(ne: "ल, फोन राखेँ है।", ro: "la, phon rākhẽ hai", en: "Right, I'll go now, okay?")
        }
    }
    /// The line as this learner says it. A greeting goes with their word for the person, once they've picked one.
    public func line(_ w: Callword?) -> Line {
        guard self == .namaste, let w else { return plain }
        return Line(ne: "नमस्ते \(w.ne)" + (w.endsInLatin ? "." : "।"), ro: "namaste \(w.ro)", en: "Hello, with your word")
    }
    /// Its recording. Nobody recorded a word that was typed in, so there it's the greeting alone.
    public func sound(_ w: Callword?) -> String { self == .namaste && w?.isTyped == true ? plain.ne : line(w).ne }
}

/// Their side of the calls.
public enum Theirs: CaseIterable, Sendable {
    case hello, namaste, well, fine, eaten, what, okay, care
    public var line: Line {
        switch self {
        case .hello: Line(ne: "हेलो?", ro: "helo?", en: "Hello?")
        case .namaste: Line(ne: "नमस्ते।", ro: "namaste", en: "Hello")
        case .well: Line(ne: "सन्चै छौ?", ro: "sanchai chhau?", en: "Are you well?")
        case .fine: Line(ne: "सन्चै छु।", ro: "sanchai chhu", en: "I'm well")
        case .eaten: Line(ne: "खाना खायौ?", ro: "khānā khāyau?", en: "Have you eaten?")
        case .what: Line(ne: "के खायौ?", ro: "ke khāyau?", en: "What did you have?")
        case .okay: Line(ne: "हुन्छ।", ro: "hunchha", en: "All right")
        case .care: Line(ne: "राम्ररी बस है।", ro: "rāmrarī basa hai", en: "Look after yourself")
        }
    }
}

/// What reached them of an answer.
public enum CallHeard: Equatable, Sendable { case line(Mine), other, nothing }

/// What stands at the bottom of the screen, from top to bottom.
public struct CallText: Equatable, Sendable {
    public var small = "", theirs: Line?, isTranslated = false, title = "", text = "", note = ""
    public init(small: String = "", theirs: Line? = nil, isTranslated: Bool = false, title: String = "", text: String = "", note: String = "") { self.small = small; self.theirs = theirs; self.isTranslated = isTranslated; self.title = title; self.text = text; self.note = note }
}
public struct CallChoice: Equatable, Sendable, Identifiable {
    public enum Style: Sendable { case big, link, chip }
    public var id: String, label: String, style: Style
    public init(_ id: String, _ label: String, _ style: Style = .big) { self.id = id; self.label = label; self.style = style }
}
/// One moment that is the learner's.
public struct YourTurn: Equatable, Sendable {
    public var want: Mine, line: Line, sound: String, head: CallText
    /// The line stands on the screen, as if someone beside them whispered it.
    public var isWhispered: Bool
    /// Words to put an answer together from while on mute: the letters, and how they sound.
    public var tiles: [[String]]
    /// Nothing came the last time, so the microphone waits until they say that they're there.
    public var isHeld: Bool
}
public enum CallPicture: Equatable, Sendable { case table, face(Pose) }
public enum CallVoice: Sendable { case them, beside, you }
/// Out of the phone on the table, right at the ear, or from the person sitting next to you.
public enum CallWay: Sendable { case far, near, beside }

/// What a call needs from whatever shows it. The app draws it, and the tests play it.
@MainActor public protocol CallStage: AnyObject {
    func look(_ p: CallPicture)
    func show(_ t: CallText)
    func speak(_ line: String, _ v: CallVoice, _ w: CallWay, slowly: Bool) async throws
    /// The call goes on in the room. Words in `known` light up, the rest is only its shape.
    func overhear(_ lines: [(voice: CallVoice, line: String)], known: Set<String>) async throws
    func room(_ isOn: Bool)
    func ring(_ isOn: Bool)
    /// Everything falls silent, and the phone is yours.
    func turn() async throws
    /// They're on the call now, or the phone has gone back.
    func hold(_ isOn: Bool)
    func choose(_ t: CallText, _ o: [CallChoice]) async throws -> String
    func yours(_ y: YourTurn) async throws -> CallHeard
    /// Who they'd like on the call, and what they call them. Kept by whoever asks.
    func meet() async throws -> Family
    func pause(_ s: Double) async throws
}

/// One family call: it's on in the room, it turns to you, and what you say decides what they say next.
/// Nothing here counts days. A line that needed help is whispered from the start in the next call, one that went well is asked for bare,
/// and every one of the first four calls brings something new. The reasons are in design/short-break.md.
@MainActor public final class FamilyCall {
    /// After this many misses the person beside them says it, and the call goes on.
    nonisolated public static let tries = 4
    enum Part: Equatable, Sendable { case greet, well, how, eaten, bye, open(Theirs) }

    public let n: Int
    public private(set) var family: Family
    public var save: (Family) -> Void = { _ in }
    private let stage: any CallStage, course: Course
    private var record: CallRecord
    /// They answered straight after another call, so nothing is asked in between.
    private let isStraightOn: Bool

    public init(_ f: Family, stage: any CallStage, day: Int = Learner.day(), isStraightOn: Bool = false, course: Course = .shared) {
        family = f; self.stage = stage; self.course = course; self.isStraightOn = isStraightOn
        n = (f.calls.last?.n ?? 0) + 1; record = CallRecord(n: n); family.practice.begin(day: day)
    }

    // MARK: what happens in which call

    /// The parts of a call, in order. Later calls keep the parts and change their order.
    nonisolated static func parts(_ n: Int) -> [Part] {
        switch n {
        case ...1: [.greet, .well, .open(.eaten)]
        case 2: [.greet, .well, .eaten, .open(.what)]
        case 3: [.greet, .well, .how, .eaten, .open(.what)]
        case 4: [.greet, .how, .well, .eaten, .bye]
        default: [[.greet, .eaten, .well, .how, .bye], [.greet, .how, .eaten, .well, .bye], [.greet, .well, .eaten, .how, .bye]][n % 3]
        }
    }
    nonisolated static func mine(_ p: Part) -> Mine? { switch p { case .greet: .namaste; case .well: .fine; case .how: .how; case .eaten: .ate; case .bye: .bye; case .open: nil } }
    /// The last call that brings a new line. After it the same call stays open.
    nonisolated public static let made = 4
    /// Someone who has been away for two days or more gets the whispers back once.
    var isBack: Bool { family.practice.away > 1 }
    /// Whispered from the start: a line that is new, one that needed more than one more try last time, and every line after a long break.
    func isWhispered(_ m: Mine) -> Bool { isBack || (family.calls.last { $0.misses[m.rawValue] != nil }?.misses[m.rawValue] ?? 2) > 1 }
    /// A line that failed in three calls running rests for a few, because it may be the ear and not the learner.
    func rests(_ m: Mine) -> Bool { m != .namaste && family.practice.lines[m.rawValue].map { $0.isAside && $0.memory.due > family.practice.sitting } ?? false }

    public var word: Callword? { n > 1 ? family.word(in: course) : nil }
    private var relative: Relative { course.relative(family.wish.lead?.who) }
    /// She, he or they, after the person in the picture. Where the course knows only "a cousin", nobody is called he or she.
    func they(_ t: String) -> String {
        let (s, be) = n == 1 || relative.face == "woman" || relative.id == "nobody" ? ("she", "is") : relative.face == "man" ? ("he", "is") : ("they", "are")
        return t.replacingOccurrences(of: "{They}", with: s.capitalisedFirst).replacingOccurrences(of: "{they}", with: s).replacingOccurrences(of: "{are}", with: be)
    }

    // MARK: the call

    /// Plays the call and what comes after it. True when they'd like the next one straight away.
    public func run() async throws -> Bool {
        if n == 1 { try await listenIn() } else { try await pickUp() }
        for p in Self.parts(n) where Self.mine(p).map({ !rests($0) }) ?? true { try await play(p) }
        try await handBack(); try await after()
        return try await goOn()
    }
    private func listenIn() async throws {
        stage.look(.table); stage.room(false)
        _ = try await stage.choose(CallText(title: "A family call is on, on speaker.", text: "You're not expected to follow it. One word will be enough.", note: "The voices and the people are computer-made."), [CallChoice("up", "Listen in"), CallChoice("mute", "I can't talk right now", .link)])
        stage.show(CallText(text: "Just listen. नमस्ते is hello, and it's all you need.")); stage.room(true)
        try await stage.overhear(Self.start, known: ["नमस्ते"])
        try await stage.turn(); stage.hold(true)
    }
    private func pickUp() async throws {
        if !isStraightOn, let m = family.promise.flatMap(Mine.init) { try await askHowItWent(m) }
        stage.look(.table); stage.room(false); stage.ring(true)
        let new = n == 3 ? "This time you ask back." : n == 4 ? "This time it's yours from hello to goodbye." : "For you. It goes a little differently each time."
        _ = try await stage.choose(CallText(title: word.map { "\($0.ne) is calling" } ?? "Your phone's ringing", text: isBack ? "It's been a while, so someone will whisper to you." : n == 2 ? "For you this time. You know how it starts." : new), [CallChoice("up", "Answer"), CallChoice("mute", "I can't talk right now", .link)])
        stage.ring(false); try await stage.turn(); stage.hold(true)
    }
    /// How the call in the room begins, the same every time, so that they can hear how much more of it they know.
    nonisolated static let start: [(voice: CallVoice, line: String)] = [(.beside, "नमस्ते।"), (.them, "नमस्ते।"), (.beside, "सन्चै हुनुहुन्छ?"), (.them, "सन्चै छु।")]

    private func play(_ p: Part) async throws {
        switch p {
        case .greet:
            stage.look(.face(.rest)); stage.show(CallText(theirs: Theirs.hello.line, text: n == 1 ? "That's for you." : "")); try await say(.hello); try await stage.pause(n == 1 ? 0.5 : 0.3)
            let (k, w) = try await exchange(.namaste, head: n == 1 ? CallText(title: they("{They} {are} waiting for you.")) : CallText(theirs: Theirs.hello.line))
            stage.look(.face(.glad)); stage.show(CallText(theirs: Theirs.namaste.line, text: k == 0 && !w ? "Nobody helped you with that." : n > 1 ? "" : k < Self.tries ? they("{They} understood you.") : "Now it's your turn to listen."))
            try await say(.namaste); try await stage.pause(0.8)
        case .well:
            try await asked(.well, translated: n == 1); let (_, _) = try await exchange(.fine, after: .well, head: CallText(theirs: Theirs.well.line, isTranslated: n == 1))
            stage.look(.face(.glad)); stage.show(CallText(text: n == 1 ? they("{They} {are} glad to hear it.") : "")); try await stage.pause(n == 1 ? 1 : 0.5)
        case .how:
            stage.look(.face(.rest)); let (k, _) = try await exchange(.how, head: CallText(title: "Now you ask.", text: they("How {are} {they}?")))
            if k < Self.tries { stage.look(.face(.laugh)) }; stage.show(CallText(theirs: Theirs.fine.line, isTranslated: isNew(.how))); try await say(.fine); try await stage.pause(0.8)
        case .eaten:
            let isFirst = isNew(.ate); try await asked(.eaten, text: isFirst ? "You've heard this one." : ""); if isFirst { try await stage.pause(0.6) }
            let (k, _) = try await exchange(.ate, after: .eaten, head: CallText(theirs: Theirs.eaten.line, isTranslated: isFirst))
            stage.look(.face(k < Self.tries ? .laugh : .glad)); stage.show(CallText(text: k == 0 ? (isFirst ? "You answered it." : "") : k < Self.tries ? they("It took a few tries, and {they} understood you.") : "Someone answered for you this time. It comes round again.")); try await stage.pause(1)
        case .bye:
            stage.look(.face(.rest)); let (k, _) = try await exchange(.bye, head: CallText(title: "Now end the call.", text: "Say that you'll go now, before the next question comes."))
            stage.look(.face(.glad)); stage.show(CallText(theirs: Theirs.okay.line)); try await say(.okay); stage.show(CallText(theirs: Theirs.care.line, isTranslated: k > 0 || isNew(.bye))); try await say(.care); try await stage.pause(0.8)
        case .open(let q): // clearly a question, clearly for them, and beyond them for now
            stage.look(.face(.ask)); stage.show(CallText(theirs: q.line, text: "Another question for you.")); try await say(q); try await stage.pause(1.5); stage.look(.face(.ear)); try await stage.pause(0.9)
            if q == .eaten { stage.show(CallText(theirs: q.line, text: "Someone beside you answers for you.")); try await stage.speak(Mine.ate.plain.ne, .beside, .near, slowly: false); stage.look(.face(.glad)); try await stage.pause(0.9) }
            else { stage.show(CallText(text: "Someone reaches for the phone.")); try await stage.speak("हेलो", .beside, .near, slowly: false) }
        }
    }
    private func isNew(_ m: Mine) -> Bool { !family.calls.contains { $0.misses[m.rawValue] != nil } }
    private func say(_ t: Theirs, slowly: Bool = false) async throws { try await stage.speak(t.line.ne, .them, .near, slowly: slowly) }
    private func asked(_ t: Theirs, translated: Bool = false, text: String = "") async throws { stage.look(.face(.ask)); stage.show(CallText(theirs: t.line, isTranslated: translated, text: text)); try await say(t); try await stage.pause(0.4) }

    /// Waits for one line of theirs. Another line changes what the relative says, and silence gets a "hello?", as on any call.
    /// Gives back how many tries didn't come through, and whether it was whispered from the start.
    private func exchange(_ m: Mine, after q: Theirs? = nil, head: CallText) async throws -> (misses: Int, isWhispered: Bool) {
        let from = isWhispered(m), sound = m.sound(word); var help = from, head = head, k = 0, isSilent = false, spoke = false
        if help { try await stage.speak(sound, .beside, .beside, slowly: false) }
        while true {
            let h = try await stage.yours(YourTurn(want: m, line: m.line(word), sound: sound, head: head, isWhispered: help, tiles: tiles(m), isHeld: k > 1 && isSilent))
            if h == .line(m) { return keep(m, k, from, spoke) }
            k += 1; isSilent = h == .nothing; spoke = spoke || !isSilent
            if k >= Self.tries { stage.show(CallText(text: "Someone beside you says it for you.")); try await stage.speak(sound, .beside, .near, slowly: false); return keep(m, k, from, spoke) }
            help = true
            switch h {
            case .line(.namaste): stage.look(.face(.glad)); stage.show(CallText(theirs: Theirs.namaste.line)); try await say(.namaste) // greeted again, they greet again
            case .line: stage.look(.face(.laugh)); stage.show(CallText(theirs: Theirs.okay.line)); try await say(.okay)
            case .other, .nothing: stage.look(.face(.ear)); stage.show(CallText(theirs: Theirs.hello.line)); try await say(.hello)
            }
            try await stage.pause(0.3)
            if let q { stage.look(.face(.ask)); stage.show(CallText(theirs: q.line, isTranslated: true)); try await say(q, slowly: true); head.isTranslated = true } else { stage.look(.face(.rest)) }
            try await stage.pause(0.25); try await stage.speak(sound, .beside, .beside, slowly: k > 1)
        }
    }
    private func keep(_ m: Mine, _ k: Int, _ whispered: Bool, _ spoke: Bool) -> (Int, Bool) {
        record.misses[m.rawValue] = k; if k == 0, !whispered { record.alone.append(m.rawValue) }
        // saying nothing at all isn't a mistake: they may be on a train
        family.practice.heard(k < Self.tries ? .right : spoke ? .other("", clearly: true) : .nothing, wanted: m.rawValue, helped: whispered || k > 0)
        return (k, whispered)
    }

    /// The words of the line and up to three others they've met, in an order that gives nothing away.
    func tiles(_ m: Mine) -> [[String]] {
        func words(_ x: Mine) -> [[String]] { let l = x.line(word); return Item.words(l.ne, l.ro) }
        let mine = words(m); if n == 1, m == .namaste { return mine }
        let met = Self.parts(n).compactMap(Self.mine); var have = Set(mine.map { $0[0] }), more: [[String]] = []
        for w in met.filter({ $0 != m }).flatMap(words) where more.count < (mine.count > 3 ? 1 : 3) && have.insert(w[0]).inserted { more.append(w) }
        var r = UInt64(n * 31 + m.rawValue.utf8.reduce(0) { $0 + Int($1) }); let all = mine + more
        return all.map { t in r = r &* 6364136223846793005 &+ 1442695040888963407; return (r >> 33, t) }.sorted { $0.0 < $1.0 }.map(\.1)
    }
    /// What an answer put together from tiles says.
    public static func reads(_ tiles: [String], _ w: Callword?) -> CallHeard {
        func bare(_ t: String) -> String { Item.words(t, t).map { $0[0] }.joined(separator: " ") }
        let s = tiles.joined(separator: " "); if s.isEmpty { return .nothing }
        return Mine.allCases.first { bare($0.line(w).ne) == s || bare($0.plain.ne) == s }.map { .line($0) } ?? .other
    }
    /// What the listening model heard. It tells one line from the others and doesn't judge how well it was said.
    public static func reads(_ h: Ear.Heard, wanted m: Mine, _ w: Callword?) -> CallHeard {
        switch h {
        case .right: .line(m)
        case .nothing: .nothing
        case .other(let l, _): Mine.allCases.first { $0.line(w).ne == l || $0.plain.ne == l }.map { .line($0) } ?? .other // the greeting without their word for the person counts too
        }
    }
    /// Every line it could have been.
    public static func lines(_ w: Callword?) -> [String] { Array(Set(Mine.allCases.flatMap { [$0.plain.ne, $0.line(w).ne] })) }

    // MARK: afterwards

    private func handBack() async throws {
        family.calls.append(record); family.practice.took(n < 2 ? 1 : 2, helped: record.alone.count < record.misses.count)
        // the first call of the path is theirs once greeting, asking, answering and ending it came through with nobody's help
        if !family.passed.contains(1), [Mine.namaste, .how, .fine, .bye].allSatisfy({ m in family.calls.contains { $0.alone.contains(m.rawValue) } }) { family.passed.append(1) }
        save(family); stage.hold(false); stage.look(.table); stage.room(true)
        if !Self.parts(n).contains(.bye) { try await stage.speak(Theirs.okay.line.ne, .them, .far, slowly: false) }
        stage.room(false)
    }
    nonisolated static let count = ["No answers", "One answer", "Two answers", "Three answers", "Four answers", "Five answers"]
    private func after() async throws {
        if n == 1 { return try await afterTheFirst() }
        let said = record.said, alone = record.alone.count, first = family.calls[0].said
        let title = said == 0 ? "You listened this time." : n == Self.made && said == record.misses.count ? "That was a whole call." : Self.count[said] + " this time" + (alone == 0 ? "" : ", \(alone == said ? "all" : Self.count[alone].split(separator: " ")[0].lowercased()) with nobody helping") + "."
        var text = said > first && said > 0 ? "The first time it was \(first == 0 ? "none" : Self.count[first].split(separator: " ")[0].lowercased())." : said == 0 ? "The same call comes round again." : ""
        if n == Self.made, said == record.misses.count { text = "From hello to goodbye, and you ended it yourself." }
        if Self.parts(n).contains(.open(.what)) {
            let a = try await stage.choose(CallText(title: title, text: (text + they(" And {they} asked you something new.")).trimmingCharacters(in: .whitespaces)), [CallChoice("what", they("What did {they} ask?")), CallChoice("hear", "Hear how the first call began", .link)])
            if a == "what" { try await tell(.what, "The answer comes with a call that isn't ready yet. Until then someone takes the phone for you.") }
            try await hearItAgain()
        } else { _ = try await stage.choose(CallText(title: title, text: text), [CallChoice("on", "Go on")]) }
        if n == 2 || n == Self.made { try await forReal(n == 2 ? .namaste : .how) }
    }
    private func afterTheFirst() async throws {
        let s = record.said
        let a = try await stage.choose(CallText(title: s > 1 ? "You were on the call, and you answered twice." : s > 0 ? "You were on the call, and you answered." : "You were on the call.", text: they("At the end {they} asked you something, and someone else had to answer.")), [CallChoice("what", they("What did {they} ask?")), CallChoice("later", "That's enough for now", .link)])
        if a == "what" { try await tell(.eaten, "It often comes right after hello. Someone answered खाएँ for you: yes, I've eaten. Next time it's your turn.") }
        let kept = family; family = try await stage.meet(); family.practice = kept.practice; family.calls = kept.calls; family.passed = kept.passed; save(family)
    }
    /// The question that stayed open is never locked: whoever wants to know, knows now.
    private func tell(_ q: Theirs, _ text: String) async throws {
        stage.look(.face(.ask)); stage.show(CallText(theirs: q.line)); try await say(q, slowly: true); try await stage.pause(0.3)
        while try await stage.choose(CallText(theirs: q.line, title: q.line.en, text: text), [CallChoice("on", "Good to know"), CallChoice("hear", "Hear it again", .link)]) == "hear" { try await say(q) }
        stage.look(.table)
    }
    /// The same opening as in the first call, with every word lit that they have by now.
    private func hearItAgain() async throws {
        let all = Set(Self.start.flatMap { Item.words($0.line, $0.line).map { $0[0] } }), known = all.intersection(Set(Mine.allCases.filter { family.practice.strength($0.rawValue) > 0 }.flatMap { Item.words($0.plain.ne, $0.plain.ro).map { $0[0] } }).union(["नमस्ते"]))
        stage.look(.table); stage.show(CallText(text: "The first call again. Back then you knew one word of it.")); stage.room(true)
        try await stage.overhear(Self.start, known: known); try await stage.pause(0.5); stage.room(false)
        let left = all.subtracting(known).count
        _ = try await stage.choose(left == 0 ? CallText(title: "There's nothing in it you don't know now.") : left == 1 ? CallText(title: "Now only one part is missing.", text: "It's what you ask them back. That's the next call.") : CallText(title: "More of it is yours now.", text: "The rest comes in the next calls."), [CallChoice("on", "Go on")])
    }
    private func forReal(_ m: Mine) async throws {
        let l = m.line(family.word(in: course))
        let a = try await stage.choose(CallText(small: "For real, not in here:", theirs: l, isTranslated: m != .namaste, title: m == .namaste ? "Start with this the next time you really talk." : "Ask this the next time you really talk."), [CallChoice("they", "When they ring", .chip), CallChoice("i", "When I ring them", .chip), CallChoice("no", "Not yet", .chip)])
        family.promise = a == "no" ? nil : m.rawValue; save(family)
        stage.show(CallText(title: a == "no" ? "That's fine." : "Good.", text: a == "no" ? "It'll be there when you want it." : "I'll ask you how it went.")); try await stage.pause(1.6)
    }
    private func askHowItWent(_ m: Mine) async throws {
        stage.look(.table); stage.room(false)
        let a = try await stage.choose(CallText(small: "You wanted to say this for real:", theirs: m.line(family.word(in: course)), title: "How did it go?"), [CallChoice("well", "They understood me", .chip), CallChoice("hard", "It was hard", .chip), CallChoice("no", "I haven't yet", .chip)])
        if a != "no" { family.promise = nil; save(family) }
        stage.show(CallText(title: a == "well" ? "That's what all of this is for." : a == "hard" ? "It counts all the same." : "It'll keep.", text: a == "hard" ? "Here it comes once more, with nobody watching." : "")); try await stage.pause(1.6)
    }
    private func goOn() async throws -> Bool {
        stage.look(.table); stage.room(false)
        var t = Self.ahead(after: n); if n == 1 { t = CallText(title: "That was your first call.", text: "The next one is for you. Take it now, or whenever you like.") }
        return try await stage.choose(t, [CallChoice("next", n < Self.made ? "Take the next call" : "Take it again"), CallChoice("stop", "Stop here", .link)]) == "next"
    }
    /// What the next call brings, for the end of one and for the home screen.
    nonisolated public static func ahead(after n: Int) -> CallText {
        switch n {
        case ...0: CallText(title: "A family call is on, on speaker.", text: "One word will be enough.")
        case 1: CallText(title: "The next call is for you.", text: "You know how it starts. Take it now, or whenever you like.")
        case 2: CallText(title: "Next, you ask them back.", text: "Take it now, or whenever you like.")
        case 3: CallText(title: "Next, a call from hello to goodbye.", text: "Take it now, or whenever you like.")
        default: CallText(title: "This call stays open.", text: "It changes a little each time. The next new one, about what you had to eat, isn't ready yet.")
        }
    }
}

/// What the home screen shows of a learner's side of the calls.
public extension Family {
    struct Known: Identifiable, Equatable, Sendable { public var mine: Mine, line: Line, isAlone: Bool; public var id: Mine { mine } }
    /// The lines they've been asked for so far, and whether the last time went without help.
    func known(in c: Course = .shared) -> [Known] {
        let w = word(in: c)
        return Mine.allCases.compactMap { m in calls.last { $0.misses[m.rawValue] != nil }.map { Known(mine: m, line: m.line(w), isAlone: $0.alone.contains(m.rawValue)) } }
    }
    /// The questions they've been asked, the newest last.
    var met: [Theirs] { (calls.last?.n ?? 0) < 1 ? [] : [.well, .eaten] + (calls.last!.n > 1 ? [.what] : []) }
}
