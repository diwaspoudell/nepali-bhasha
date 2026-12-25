import Foundation

/// An invented conversation with its right answers, to find out how well Apple's model understands people on a real iPhone.
public struct Talk: Decodable, Sendable, Identifiable {
    public struct Want: Decodable, Sendable {
        public struct Day: Decodable, Sendable { public let what: String, month: Int?, weeks: Int? }
        public let people: [Wish.Someone]?, how: String?, wants: [String]?, date: Day?, knows: String?, purpose: String?
    }
    public let n: Int, kind: String, say: [String: String], want: Want
    public var id: Int { n }
    /// The day the conversations are written for, so that "in six weeks" stays six weeks.
    public static let today = ISO8601DateFormatter().date(from: "2026-12-25T09:00:00Z")!
    public static func all() throws -> [Talk] { try JSONDecoder().decode([Talk].self, from: Data(contentsOf: Bundle.module(named: "answers"))) }

    public func answer(to q: Wish.Question) -> String { say[q.isVague ? "vague" : q.field.rawValue] ?? "not sure" }
    /// Plays the whole conversation with whatever reads the answers.
    public func play(isolation: isolated (any Actor)? = #isolation, _ read: (String, Wish.Question, Wish) async throws -> Reading) async rethrows -> Wish {
        var w = Wish()
        while let q = w.next {
            let said = answer(to: q); w.asked.append(q.field)
            w.take(Wish.isUnsure(said) ? Reading() : try await read(said, q, w), said: said, asked: q.field, today: Self.today)
        }
        return w
    }
    /// What came out wrong, one line each. Six fields were asked for.
    public func faults(_ w: Wish) -> [String] {
        var out: [String] = []
        func same<T: Equatable>(_ what: String, _ a: T?, _ b: T?) { if a != b { out.append("\(what): \(a.map { "\($0)" } ?? "nothing") for \(b.map { "\($0)" } ?? "nothing")") } }
        func names(_ p: [Wish.Someone]) -> String? { p.isEmpty ? nil : p.map { $0.who + ($0.age == "child" ? " (child)" : "") }.joined(separator: ", ") }
        same("people", names(w.people), names(want.people ?? [])); same("how", w.how, want.how); same("wants", w.wants, want.wants); same("purpose", w.purpose, want.purpose)
        if w.asked.contains(.knows) || w.knows != nil { same("knows", w.knows, want.knows) } // five questions can run out before this one
        let d = w.date, at = d.flatMap { Int($0.on.dropFirst(5).prefix(2)) }
        if d?.what != want.date?.what || (want.date?.month).map({ $0 != at }) ?? false || (want.date?.weeks).map({ $0 != w.weeks(from: Self.today) }) ?? false {
            out.append("day: \(d.map { "\($0.what) \($0.on)" } ?? "nothing") for \(want.date.map { "\($0.what) \($0.month.map { "month \($0)" } ?? "in \($0.weeks ?? 0) weeks")" } ?? "nothing")")
        }
        return out
    }
}
