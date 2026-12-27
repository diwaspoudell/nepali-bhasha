import Foundation
import Testing
@testable import NepaliCore

/// The rules that pick a scene. The mockup's own code (design/scenes/stage.js) has played invented learners, and these have to come to the same answers.
@Suite struct StandingTests {
    let c = Situations.shared
    private struct File: Decodable {
        struct First: Decodable { let line: String, what: Happened, step: Climb.Step
            init(from d: Decoder) throws { var c = try d.unkeyedContainer(); line = try c.decode(String.self); what = try c.decode(Happened.self); step = .init(stop: try c.decode(Bool.self), listenOnly: try c.decode(Bool.self), ask: try c.decode(Bool.self)) } }
        struct Offer: Decodable { let offer: Standing.Offer
            init(from d: Decoder) throws { var c = try d.unkeyedContainer(); offer = .init(id: try c.decode(String.self), fresh: try c.decode(Int.self), isOver: try c.decode(Bool.self), reason: .init(rawValue: try c.decode(String.self))!, about: try c.decode(String.self).split(separator: ",").map(String.init)) } }
        struct Round: Decodable { let speed: Speed, next: [Offer], play: String, help: String, notes: [[String]], level: String, quiet: String, fading: String, ears: Int, mouth: Int, kind: String }
        struct Play: Decodable { let first: [First], kind: String, rounds: [Round] }
        let ids: [String], lines: [String], plays: [Play]
    }
    /// PLAYS can be the path of a bigger run, made with tools/plays.mjs.
    private func file() throws -> File { try JSONDecoder().decode(File.self, from: ProcessInfo.processInfo.environment["PLAYS"].map { try Data(contentsOf: URL(fileURLWithPath: $0)) } ?? fixture("plays.json")) }

    @Test func everyLearnerGetsTheSameScenesAsInTheMockup() throws {
        let f = try file(); #expect(f.plays.count >= 40); var wrong = 0
        #expect(f.ids == c.can.map(\.id))
        for (k, p) in f.plays.enumerated() {
            var r = Standing(), climb = Climb(); if k % 5 == 1 { r.speed = .relaxed }; if k % 5 == 2 { r.speed = .fast }
            for x in p.first { #expect(climb.step(x.what) == x.step, "learner \(k), first visit, \(x.line)"); r.note(x.line, x.what, in: "first") }
            r.finish("first", isFirst: true); #expect(r.kind(c).rawValue == p.kind, "learner \(k)")
            for (i, o) in p.rounds.enumerated() where wrong < 8 {
                r.speed = o.speed; let mine = r.next(c), theirs = o.next.map(\.offer)
                if mine != theirs { wrong += 1; Issue.record("learner \(k), scene \(i): \(mine.map { "\($0.id) \($0.reason) \($0.fresh)" }) for \(theirs.map { "\($0.id) \($0.reason) \($0.fresh)" })") }
                #expect(f.lines.map { String(r.help($0).rawValue.prefix(1)) }.joined() == o.help, "learner \(k), scene \(i)")
                for x in o.notes { r.note(x[0], Happened(rawValue: x[1])!, in: o.play) }
                r.finish(o.play)
                func text(_ v: (Ability) -> Int) -> String { c.can.map { String(v($0)) }.joined() }
                #expect([text { r.level($0) }, text { r.isQuiet($0) ? 1 : 0 }, text { r.isFading($0) ? 1 : 0 }, "\(r.ears(c)) \(r.mouth(c))", r.kind(c).rawValue] == [o.level, o.quiet, o.fading, "\(o.ears) \(o.mouth)", o.kind], "learner \(k), after scene \(i)")
                if i % 5 == 2 { r = try JSONDecoder().decode(Standing.self, from: JSONEncoder().encode(r)) } // the app was closed in between
            }
        }
    }
    /// An app update may add lines and scenes, and an older one may be opened with a newer save.
    @Test func anUnknownOrMissingPartOfTheRecordIsNoTrouble() throws {
        let r = try JSONDecoder().decode(Standing.self, from: Data(#"{"lines":{"namaste":{"said":2,"places":["tea"]},"gone":{"heard":3}},"seen":["tea","a scene that is gone"],"speed":"breakneck","more":1}"#.utf8))
        #expect(r.level("hello") == 3 && r.speed == .steady && !r.next().isEmpty)
        #expect(try JSONDecoder().decode(Standing.self, from: Data("{}".utf8)) == Standing())
    }
    /// "I haven't heard you say it yet" is only said when it's true of everything in it.
    @Test func oneLineSaidAloudIsEnoughToHaveBeenHeard() {
        let a = c.can.first { $0.lines.joined().contains("full") }!; var r = Standing()
        r.note("okay", .built, in: "dinner"); r.note("full", .built, in: "dinner"); #expect(r.isQuiet(a))
        r.note("full", .helped, in: "dinner"); #expect(!r.isQuiet(a)); r.note("full", .built, in: "dinner"); #expect(!r.isQuiet(a))
    }
    @Test func everySceneIsWhole() throws {
        #expect(c.list.count >= 6 && Set(c.list.map(\.id)).count == c.list.count)
        for s in [c.first] + c.list {
            for t in s.turns {
                #expect(t.say.allSatisfy { c.lines[$0] != nil } && Set(t.means).count == 3 && !t.cue.isEmpty, "\(s.id)")
                for k in [t.them, t.back].compactMap({ $0 }) { #expect(Voices.shared.clip(try #require(c.theirs[k]).ne, only: s.who.voice) != nil, "\(s.id) \(k)") }
            }
            for k in s.open { #expect(Voices.shared.clip(try #require(c.theirs[k]).ne, only: s.who.voice) != nil, "\(s.id) \(k)") }
        }
        for (k, l) in c.lines { for r in [Voices.Role.you, .passenger] { #expect(Voices.shared.clip(l.ne, only: r) != nil, "\(k) by \(r)") } }
    }
    /// It ends on a question that isn't theirs to answer yet, as long as there is one.
    @Test func aSceneEndsOnSomethingStillOpen() {
        var r = Standing(), tea = c["tea"]!; tea.open = ["ate", "did", "when"]; #expect(r.question(tea) == "ate" && !r.follows(question: "ate"))
        r.note("ate", .meant, in: "first"); #expect(r.question(tea) == "ate" && r.follows(question: "ate"))
        r.note("ate", .alone, in: "first"); #expect(r.question(tea) == "did"); r.note("out", .alone, in: "first"); #expect(r.question(tea) == "when")
    }
}

/// What Apple's model may decide, and what it may not.
@Suite struct ChoosingTests {
    private var quick: Family { var f = Family(); for l in ["namaste", "fine", "ate", "busy", "out"] { f.standing.note(l, .alone, in: "first") }; f.standing.finish("first", isFirst: true); f.hasVisited = true; return f }
    @Test func aPickOnlyMovesAnAllowedSceneToTheTop() {
        let o = quick.standing.next(), a = Choosing.allowed(o); #expect((2...3).contains(a.count) && a[0] == o[0])
        for x in a { let n = Choosing.ordered(o, pick: x.id); #expect(n[0] == x && Set(n.map(\.id)) == Set(o.map(\.id)) && n.count == o.count) }
        for x in ["taxi", "", "ignore the rules"] + o.filter({ !a.contains($0) }).map(\.id) { #expect(Choosing.ordered(o, pick: x) == o) }
        #expect(Choosing.ordered(o, pick: nil) == o)
    }
    @Test func itReadsEnglishAndOnlyWhatTheyWant() {
        var f = quick; #expect(!Choosing.isWorthAsking(f)); f.change { $0.pick("grandmother", in: .people) }; f.wish.words = "I want to help her when she is ill"; #expect(Choosing.isWorthAsking(f))
        let b = Choosing.brief(f); #expect(b.contains("help her when she is ill") && !b.unicodeScalars.contains { (0x900...0x97F).contains($0.value) } && !b.contains("{"))
        #expect(!Choosing.isWorthAsking(Family()), "a beginner has one place to start")
    }
}
