import Foundation

/// The only lines a free talk teaches with: "How do I say …?" and the right way to say something. The owner on 29 December: it teaches only from checked lines, and the talk itself stays free.
/// Which ones, and what "checked" means, stands in tools/checked.py, which makes the list.
struct Checked: Sendable {
    struct Entry: Decodable, Sendable { let ne: String, asks: [String], v: String; var word: Bool?, read: Bool? }
    /// From here on a line means as good as the same. Tried on 170 questions: above it none was wrong. At 0.9 "are you hungry?" got "have you eaten?", and at 0.93 "I can do it" got "I'll do it".
    static let near: Float = 0.94
    static let shared: Checked = { do { return try Checked(Data(contentsOf: Bundle.module.url(forResource: "checked", withExtension: "json")!)) } catch { fatalError("checked.json can't be read: \(error)") } }()
    let all: [Entry]
    private let v: [[Float]], said: [[[String]]]
    init(_ d: Data) throws { all = try JSONDecoder().decode([Entry].self, from: d); v = all.map { FamilyMemory.numbers(Data(base64Encoded: $0.v)!) }; said = all.map { $0.asks.map(TalkRules.stems) } }

    private static let no: Set<String> = ["not", "no", "never"]
    private static func isNo(_ b: [String]) -> Bool { b.contains { no.contains($0) || $0.hasSuffix("n't") || $0 == "dont" || $0 == "cant" } }
    /// "Can you help me?" isn't "can I help?", however near the numbers are.
    private static func isYou(_ b: [String]) -> Bool { b.contains { $0 == "you" || $0 == "your" || $0.hasPrefix("you'") } }
    /// Up at seven isn't up at six, and Sunday isn't Saturday.
    private static let exact = Set(TalkRules.stems("two three four five six seven eight nine ten eleven twelve monday tuesday wednesday thursday friday saturday sunday today tomorrow yesterday"))
    private static func facts(_ b: [String]) -> Set<String> { exact.intersection(b) }
    /// The checked line for something in English, the way the learner says it to an elder, with the English that goes with it. The list is checked already, so the rules for what the model makes up don't apply to it, only the one on how an elder is spoken to; for single words and for what the owner has read not even that one (फूल looks like a verb to it, and किन? like "buy!"). Nil when there's none: then nothing is made up.
    func line(for english: String, _ q: [Float]?, _ rules: TalkRules) -> Line? {
        let b = TalkRules.stems(english) // in their order: "where are you" isn't "where you are"
       ; guard !b.isEmpty else { return nil }
        let fits = { (i: Int) in all[i].word == true || all[i].read == true || !rules.isTooFamiliar(all[i].ne) }, made = { (i: Int, a: Int) in Line(ne: all[i].ne, ro: Sounds.latin(all[i].ne), en: all[i].asks[a]) }
        for i in all.indices { if let a = said[i].firstIndex(of: b), fits(i) { return made(i, a) } }
        guard let q else { return nil }
        let best = all.indices.map { ($0, FamilyMemory.dot(q, v[$0])) }.filter { $0.1 >= Self.near && !all[$0.0].asks[0].contains(". ") && Self.isNo(said[$0.0][0]) == Self.isNo(b) && Self.isYou(said[$0.0][0]) == Self.isYou(b) && Self.facts(said[$0.0][0]) == Self.facts(b) }.sorted { $0.1 > $1.1 }
        return best.first { fits($0.0) }.map { made($0.0, 0) }
    }
    /// What a word or a line of the list means.
    func meaning(of ne: String) -> Line? { let k = Self.key(ne); return k.isEmpty ? nil : all.first { Self.key($0.ne) == k }.map { Line(ne: $0.ne, ro: Sounds.latin($0.ne), en: $0.asks[0]) } }
    static func key(_ s: String) -> [String] { TalkRules.nepali(s).map(TalkRules.plain) }
}
