import Foundation

/// For learners who chose the bigger download: what someone meant, when they said something other than the line asked for.
/// A small model on the iPhone writes down what it heard and picks one of these meanings. It never writes anything into the app.
public struct Meanings: Codable, Sendable {
    public struct Meaning: Codable, Sendable, Equatable { 
        public var id: String, en: String, examples: [String]
        /// What the learner did, told back to them: “You asked how far it is.”
        public var you: String?
    }
    public var who: String, to: String, meanings: [Meaning]

    public static let all: [String: Meanings] = {
        guard let u = Bundle.module.url(forResource: "meanings", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: Meanings].self, from: d)) ?? [:]
    }()

    /// The letters the model chooses between, one for each meaning.
    public var letters: [String] { meanings.indices.map { String(UnicodeScalar(UInt8(65 + $0))) } }
    /// The same for the whole scene, so the iPhone reads it only once.
    public var question: String {
        let list = zip(letters, meanings).map { "\($0): \($1.en). For example: \($1.examples.joined(separator: " / "))" }.joined(separator: "\n")
        return "In a language lesson, \(who) who is a beginner in Nepali speaks to \(to). Their Nepali may have mistakes, and it was written down from speech, so a word may be misheard. What do they mean?\n\n\(list)\n\nAnswer with one letter only.\n\nThey say: "
    }
    public static let transcribe = "Transcribe the following speech segment in Nepali into Nepali text. Only output the transcription."

    /// How likely each letter was, as logarithms, turned into a meaning and how sure the model is.
    public func understood(_ heard: String, _ scores: [Double]) -> Understood? {
        guard scores.count == meanings.count, let top = scores.max(), top.isFinite, let i = scores.firstIndex(of: top) else { return nil }
        return Understood(heard: heard, meaning: meanings[i].id, sure: 1 / scores.reduce(0) { $0 + exp($1 - top) })
    }
}

public struct Understood: Sendable, Equatable {
    public var heard: String, meaning: String, sure: Double
    public init(heard: String, meaning: String, sure: Double) { self.heard = heard; self.meaning = meaning; self.sure = sure }
    /// Below this the person in the scene asks again. In tests off the phone about one in ten was still wrong above it.
    public static let enough = 0.7
}

/// What it counts for in the scene.
public enum Sense: Sendable, Equatable {
    /// They said the line asked for. The model wrote down the same words.
    case said
    /// They meant it, in their own words.
    case meant
    /// They made another move, one they already have a line for.
    case instead(Item)
    /// They didn't understand, so the last thing said comes again.
    case lost
    /// Understood, but there's no move for it here.
    case aside(Meanings.Meaning)
    /// Not sure enough: ask them to say it again.
    case unsure
}

public extension Prompt {
    /// A guess never decides: anything unsure, or that this scene has no move for, changes nothing.
    func sense(of u: Understood, in scene: String) -> Sense {
        if Item.sounds(like: u.heard, line.ne) { return .said }
        guard u.sure >= Understood.enough, let item, let m = Meanings.all[scene]?.meanings.first(where: { $0.id == u.meaning }) else { return .unsure }
        if m.id == "lost" { return .lost }
        if m.id == Self.meaning(of: item) { return .meant }
        // the longest line they have for it: that's what they were reaching for
        if let other = others.filter({ Self.meaning(of: $0) == m.id }).max(by: { $0.level < $1.level }) { return .instead(other) }
        return m.you == nil ? .unsure : .aside(m)
    }
    /// Calling the mother आमा is a greeting; in the taxi a family word is a move of its own.
    static func meaning(of i: Item) -> String { i.scene == "dinner" && i.family == "name" ? "greet" : i.family }
}

public extension Item {
    /// The same words, whatever was written differently for the same sound: a long or short i and u, a dot or a half moon, spaces.
    static func sounds(like a: String, _ b: String) -> Bool { let x = plain(a); return !x.isEmpty && x == plain(b) }
    private static func plain(_ s: String) -> String {
        let same: [Unicode.Scalar: Unicode.Scalar] = ["ी": "ि", "ू": "ु", "ई": "इ", "ऊ": "उ", "ँ": "ं", "श": "स", "ष": "स", "व": "ब", "ण": "न"]
        var out = String.UnicodeScalarView()
        // letters and signs of the script, without its joiner, full stops and numbers
        for c in s.precomposedStringWithCanonicalMapping.unicodeScalars where (0x0900...0x097F).contains(c.value) && c.value != 0x094D && !(0x0964...0x0970).contains(c.value) { out.append(same[c] ?? c) }
        return String(out)
    }
}

public extension Meanings {
    /// Which of the moves on offer they made, when they spoke instead of tapping one.
    static func choice(_ u: Understood, among o: [Choice]) -> Int? { u.sure < Understood.enough ? nil : o.firstIndex { $0.meaning == u.meaning } }
}
