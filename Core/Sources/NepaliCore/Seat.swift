import Foundation

/// The first conversation, with the passenger in the next seat. It gives only a starting guess, which the scenes then check.
@MainActor public struct Seat {
    unowned let stage: Stage
    let content: Content, random: () -> Double
    public init(stage: Stage, content: Content = .shared, random: @escaping () -> Double = { .random(in: 0..<1) }) { self.stage = stage; self.content = content; self.random = random }

    private func shuffled<T>(_ a: [T]) -> [T] { a.enumerated().map { (random(), $0.offset, $0.element) }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2) }

    /// 0 to 5: how far they got.
    public func play() async throws -> Int {
        var best = 0, misses = 0, i = 0, n = 0; let unsure = "I'm not sure"
        while i < 5, n < 4, misses < 2 {
            let q = content.seat[i]; n += 1
            try await stage.says([q.asked], nil, hidingLast: false)
            let others = shuffled(content.seat.filter { $0 != q }.map(\.asked.en)).prefix(2)
            let options = shuffled([q.asked.en] + others + [unsure]).filter { $0 != unsure } + [unsure]
            let a = try await stage.pick("What are they asking?", options, hint: n < 2 ? "The passenger beside you starts to talk. The answers are practice lines, not facts about you." : "")
            guard options[a] == q.asked.en else {
                misses += 1; i = i == 0 ? 5 : i - 1
                if i < 5, best > i { i = 5 }
                continue
            }
            let r = try await stage.make(Prompt(line: q.answer, cue: "Say it back: “\(q.answer.en)”", tiles: Item.words(q.answer.ne, q.answer.ro)))
            if r.answer != .missed { best = i + 1 } else { misses += 1 }
            i += r.answer == .easy ? 2 : 1
            if i == 5, best < 5 { i = 4 + (n > 3 ? 1 : 0) }
        }
        try await stage.tap("Walk out to the taxis", hint: best > 3 ? "You can hold a conversation. Tonight starts with whole phrases, and longer ones come fast if they hold." : best > 1 ? "You can answer simple questions. Tonight starts with words you may know, and skips ahead when they hold." : best > 0 ? "You can handle a greeting. Tonight starts with single words." : "That was a lot. Tonight starts with one word.")
        return best
    }
}
