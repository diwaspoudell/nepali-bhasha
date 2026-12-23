import Foundation

/// Everything the app teaches, read from content/course.json. No Nepali is written in code and none
/// is generated: the on-phone AI may only choose among these lines.
struct Course: Codable {
    struct Review: Codable { let status: String; let note: String }
    struct Reason: Codable, Identifiable { let id, en, next: String }
    struct Answer: Codable, Hashable { let text: String; var ro: String? }
    struct Question: Codable, Identifiable {
        let id: String, skill: Skill, level: Int
        var ne, ro, say, who, tip: String?
        let question: String, scriptOnly: Bool, ordering: Bool
        /// The first answer is right. For ordering questions this is the right order.
        let answers: [Answer]
    }
    struct Line: Codable, Hashable { let ne, ro, en: String }
    struct Letters: Codable { let word: Line; let pieces, decoys: [Answer]; let tip: String }
    struct Order: Codable { let say, ne, ro: String; let tiles: [Answer]; let tip: String }
    struct IsWord: Codable { let ne, ro, en, answer: String }
    struct Dial: Codable {
        struct Level: Codable { let pronoun, pronounRo, ne, ro: String }
        struct Person: Codable { let id: String; let answer: Int; let en, right, wrong: String }
        let say: String, levels: [Level], people: [Person]
    }
    struct Reply: Codable, Hashable {
        /// 2 is natural, 1 works, 0 needs a fix.
        let fit: Int
        let ne, ro, en, coach: String
        var better: String?
        var answer: Line?
    }
    struct Turn: Codable { let line: Line; let replies: [Reply] }
    struct Talk: Codable { let person: String; let goals: [String]; let turns: [Turn]; let bye: Line }
    struct Stop: Codable { let name: String; let metres: Int; let x, y: Double; var scene: String? }
    struct Word: Codable, Identifiable { let id, ne, ro, en: String; let known: Bool; var example: Line? }
    struct Person: Codable, Identifiable { let id, ne, en, about: String; let open: Bool }
    struct Thing: Codable, Identifiable { let id, ne, ro, en: String; let sees: [String] }
    struct Number: Codable { let value: Int; let ne, ro, en: String }
    struct Trace: Codable, Hashable { let ne, ro, hint: String }
    struct Phrase: Codable, Identifiable, Hashable { let id, ne, ro, en, also: String }
    struct Note: Codable, Identifiable { let id, text, about: String }

    let version: Int, review: Review, reasons: [Reason], check: [Question], letters: Letters, order: Order
    let isWords: [IsWord], dial: Dial, talk: Talk, stops: [Stop], words: [Word], people: [Person]
    let things: [Thing], numbers: [Number], trace: [Trace], phrases: [Phrase], notes: [Note], diary: Line

    static let shared: Course = {
        let url = Bundle.main.url(forResource: "course", withExtension: "json")!
        return try! JSONDecoder().decode(Course.self, from: Data(contentsOf: url))
    }()

    /// Changes once a day, the same on the widget and in the app.
    func word(on day: Date, calendar: Calendar = .current) -> Word {
        let fresh = words.filter { !$0.known }
        let n = calendar.dateComponents([.day], from: Date(timeIntervalSince1970: 0), to: day).day ?? 0
        return fresh[((n % fresh.count) + fresh.count) % fresh.count]
    }
}

enum Skill: String, Codable, CaseIterable, Identifiable {
    case script, words, grammar, respect
    var id: String { rawValue }
    var title: String { switch self { case .script: "Reading"; case .words: "Words"; case .grammar: "Sentences"; case .respect: "Respect" } }
}
