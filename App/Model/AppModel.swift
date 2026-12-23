import SwiftUI
import Observation

enum Round: String, Codable, CaseIterable {
    case letters, order, isWords, dial, say
    var title: String {
        switch self {
        case .letters: "Read your first word"
        case .order: "The verb goes last"
        case .isWords: "Two words for “is”"
        case .dial: "The respect dial"
        case .say: "Say it out loud"
        }
    }
}

/// The adaptive level check: it asks what is nearest to your level, and moves the level as you answer.
struct LevelCheck {
    static let length = 6
    private(set) var level = 1.0
    private(set) var asked: [Course.Question] = []
    private(set) var scores: [Skill: Double]
    let bank: [Course.Question]

    init(bank: [Course.Question], scores: [Skill: Double] = LevelCheck.blank) { self.bank = bank; self.scores = scores }
    static let blank: [Skill: Double] = [.script: 6, .words: 10, .grammar: 5, .respect: 5]
    var isOver: Bool { asked.count >= Self.length }

    mutating func next() -> Course.Question? {
        guard !isOver else { return nil }
        let done = Set(asked.map(\.id))
        func cost(_ q: Course.Question) -> Double { abs(Double(q.level) - level) + 0.9 * Double(asked.filter { $0.skill == q.skill }.count) }
        let q = bank.filter { !done.contains($0.id) }.enumerated().min { (cost($0.element), $0.offset) < (cost($1.element), $1.offset) }?.element
        if let q { asked.append(q) }
        return q
    }

    mutating func answer(_ q: Course.Question, right: Bool) {
        let old = scores[q.skill] ?? 0, l = Double(q.level)
        scores[q.skill] = right ? max(old, 24 + l * 20) : min(old, l * 11)
        level = min(4, max(1, level + (right ? 0.8 : -0.5)))
    }
}

struct Progress: Codable {
    var started = false
    var reason = "travel"
    var scores: [String: Double] = [:]
    var metres = 1400
    var stop = 0
    var strength: [String: Int] = [:]
    var missed: [String] = []
    var days: Set<String> = []
}

@MainActor @Observable
final class AppModel {
    enum Phase { case welcome, reason, check, ridge, home }
    enum Cover: String, Identifiable { case lesson, talk, hunt, hands, write, diary, help; var id: String { rawValue } }
    enum Tab: Hashable { case trail, practice, words, talk }

    let course = Course.shared
    var progress: Progress { didSet { save() } }
    var phase: Phase
    var cover: Cover?
    var tab = Tab.trail
    private let file: URL

    init(file: URL = .applicationSupportDirectory.appending(path: "progress.json")) {
        self.file = file
        let p = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Progress.self, from: $0) } ?? Progress()
        progress = p
        phase = p.started ? .home : .welcome
    }

    private func save() {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(progress).write(to: file, options: .atomic)
    }

    func score(_ s: Skill) -> Double { progress.scores[s.rawValue] ?? LevelCheck.blank[s]! }
    static func level(_ n: Double) -> String { n >= 60 ? "Strong" : n >= 24 ? "Some" : "New to you" }
    var reason: Course.Reason { course.reasons.first { $0.id == progress.reason } ?? course.reasons[0] }
    func scene(_ i: Int) -> String { course.stops[i].scene ?? reason.next }

    /// The lesson skips what the check showed you know.
    var rounds: [Round] {
        Round.allCases.filter { $0 == .letters ? score(.script) < 40 : $0 == .order ? score(.grammar) < 55 : true }
    }

    func finishCheck(_ c: LevelCheck) {
        progress.scores = Dictionary(uniqueKeysWithValues: c.scores.map { ($0.key.rawValue, $0.value) })
        phase = .ridge
    }

    /// Metres come from what you said in the conversation.
    @discardableResult
    func finishTalk(good: Int, missed: [String]) -> Int {
        let gain = 60 + 30 * good
        var p = progress
        p.metres += gain; p.stop = max(p.stop, 1)
        for s in Skill.allCases { p.scores[s.rawValue] = min(100, score(s) + 16) }
        for id in ["chiya", "kati", "mitho"] { p.strength[id] = min(3, (p.strength[id] ?? 1) + 1) }
        p.missed = Array((missed + p.missed).prefix(20))
        p.days.insert(Date.now.formatted(.iso8601.year().month().day()))
        progress = p
        return gain
    }
    func strength(_ w: Course.Word) -> Int { w.known ? 3 : progress.strength[w.id] ?? 1 }

    func startOver() { progress = Progress(); phase = .welcome; cover = nil; tab = .trail }
}
