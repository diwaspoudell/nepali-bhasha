import Foundation
import Testing
@testable import NepaliCore

/// The course inside the talk: the same rules as tools/talk/ability.py, on the same lines and the same learners.
struct GrowthTests {
    private let course = TalkCourse.shared
    private func file<T: Decodable>(_ n: String, _ t: T.Type) throws -> T { try JSONDecoder().decode(t, from: Data(contentsOf: Bundle.module.url(forResource: n, withExtension: "json", subdirectory: "Fixtures")!)) }

    @Test func everyLineShowsWhatItShows() throws {
        struct F: Decodable { var shows: [String: [String]], shows_not: [[String]] }
        let f = try file("abilities-lines", F.self); #expect(Set(f.shows.keys) == Set(course.order))
        for (k, l) in f.shows { for x in l { #expect(course.shown(x).contains(k), "\(k): \(x)") } }
        for x in f.shows_not { #expect(!course.shown(x[0]).contains(x[1]), "\(x[1]): \(x[0])") }
        #expect(course.shown("How do I say goodbye?").isEmpty && course.shown("").isEmpty)
    }
    /// What the person gets of an ability is English, and nobody at home is led to what needs a child or a shop.
    @Test func noTopicFeedsAnAnswer() {
        for k in course.order { let a = course[k]!; #expect(!(a.topics.joined() + a.can).unicodeScalars.contains { (0x900...0x97F).contains($0.value) }, "\(k)"); #expect(!a.topics.isEmpty && !a.topics.contains("") && !a.can.isEmpty); for n in a.needs { #expect(course[n] != nil && course[n]!.with == nil, "\(k) needs \(n)") } }
    }
    /// What's offered to somebody who's stuck is a checked line, and it does what it's offered for.
    @Test func whatIsOfferedIsChecked() {
        for k in course.order { let a = course[k]!; for l in a.offer ?? [] { #expect(Checked.shared.meaning(of: l) != nil && course.shown(l).contains(k), "\(k): \(l)") }; #expect(a.to == nil || a.offer?.isEmpty == false, "\(k)") }
        #expect(["Did you eat something good?", "You look tired, are you hungry?", "What did you do yesterday?", "How are you today?", "Hari called."].map(course.answering) == ["ate", "state", "past", "well", nil])
    }
    @Test func theSameLearnersAreLedTheSameWay() throws {
        enum Bit: Decodable { case text(String), number(Int); init(from d: any Decoder) throws { let c = try d.singleValueContainer(); if let n = try? c.decode(Int.self) { self = .number(n) } else { self = .text(try c.decode(String.self)) } } }
        struct L: Decodable { var wants: [String], steps: [[Bit]], states: [String: Int] }
        for l in try file("abilities-trace", [L].self) {
            var g = Growth()
            for (i, s) in l.steps.enumerated() {
                guard case .text(let k) = s[0], case .number(let how) = s[1], case .text(let place) = s[2] else { Issue.record("a step can't be read"); return }
                let mine = g.next(l.wants, but: Set([g.last].compactMap { $0 })); #expect(mine == k, "\(l.wants), talk \(i)"); guard mine == k else { break }
                g.note("aama", place, alone: how == 2 ? [k] : [], helped: how == 1 ? [k] : [], aim: k)
            }
            #expect(l.states.allSatisfy { g.at($0.key) == $0.value }); #expect(g.n == l.steps.count)
        }
    }
    @Test func whatIsSaidAfterwards() {
        var g = Growth(); #expect(g.says(next: "ate") == nil)
        g.note("aama", "a", alone: ["ate", "state", "why", "who"], aim: "why"); #expect(g.says(next: nil) == "You managed to ask why and say you've eaten, on your own for the first time, and 2 other things too.")
        g.note("aama", "b", alone: ["ate"], helped: ["day"], aim: "day"); #expect(g.says(next: "day") == nil); #expect(g.at("ate") == 3 && g.at("day") == 1)
        #expect(g.topic("why") != Growth().topic("why") && g.topic("ate") == Growth().topic("ate")) // the same thing isn't on their mind twice
        g.note("aama", "c", alone: ["day"]); #expect(g.says(next: "well") == "You managed to talk about your day, on your own for the first time. Next, try to say how you are.")
    }
    /// A little word they heard, once each and only when they managed nothing new. A name with the same letters is no little word.
    @Test func aLittleWordIsExplained() {
        let c = TalkCourse.shared, all = c.small.map(\.id); #expect(c.small.allSatisfy { c.smallWord(in: [$0.line], but: all.filter { x in x != $0.id }) == $0.id })
        #expect(c.smallWord(in: ["गोर्खा गएको।", "पनीर किनेँ।", "लसुन छैन।", "खान मन छैन"], but: []) == nil); #expect(c.smallWord(in: ["ल, भोलि आऊ है।"], but: ["okay"]) == "right")
        var g = Growth(); g.note("aama", "a", alone: ["ate"], heard: ["भोलि आऊ है।"]); #expect(g.explains() == nil)
        g.note("aama", "b", alone: ["ate"], heard: ["भोलि आऊ है।", "ल, हुन्छ।"]); #expect(g.explains() == "You heard है, \u{201C}hai\u{201D}. At the end of a line it asks for a quick okay: फोन गर है। Do call, okay?")
        g.note("aama", "c", alone: [], heard: ["भोलि आऊ है।", "ल, हुन्छ।"]); #expect(g.explains()?.hasPrefix("You heard ल") == true); g.note("aama", "d", alone: [], heard: ["ल, हुन्छ है।"]); #expect(g.explains() == nil)
        for k in all { var g = Growth(); g.note("aama", "a", alone: [], heard: [c.small.first { $0.id == k }!.line]); #expect(g.explains() != nil) }
    }
}
