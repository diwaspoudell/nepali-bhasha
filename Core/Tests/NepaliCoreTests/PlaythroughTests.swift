import Foundation
import Testing
@testable import NepaliCore

/// Someone invented in front of the screen: what they answer, and what they press.
@MainActor private final class Player2: SceneStage {
    var hears: (Moment, _ tries: Int) -> Caught, press: (Page, [Option]) -> String?, kin = Relation(who: "partner's mother", word: "mami"), sight: Sight?
    private(set) var pages: [Page] = [], labels: [String] = [], moments: [Moment] = [], spoken: [(line: String, role: Voices.Role)] = [], looks: [String] = [], asked = 0, isAway = false, isQuiet = false
    private var last: [String] = [], tries = 0
    init(_ hears: @escaping (Moment, Int) -> Caught, press: @escaping (Page, [Option]) -> String? = { _, _ in nil }) { self.hears = hears; self.press = press }
    func look(_ p: String, zoom: Double) { looks.append(p) }
    func away(_ a: Bool) { isAway = a }
    func show(_ p: Page) { pages.append(p) }
    func choose(_ p: Page, _ o: [Option]) async throws -> String { pages.append(p); labels += o.map(\.label); return press(p, o) ?? o[0].id }
    func speak(_ line: String, _ r: Voices.Role, slowly: Bool) async throws { spoken.append((line, r)) }
    func turn() { last = [] }
    func answer(_ m: Moment) async throws -> Caught { pages.append(m.page); moments.append(m); if last != m.wanted { last = m.wanted; tries = 0 }; tries += 1; #expect(tries < 12, "it never ends"); return tries < 12 ? hears(m, tries) : .out }
    func find(_ p: Page) async throws -> Sight? { sight }
    func who(is them: Situation.Who) async throws -> Relation { asked += 1; return kin }
    func quiet(_ q: Bool) { isQuiet = q }
    func pause(_ s: Double) async throws {}
    var words: String { (pages.flatMap { [$0.title, $0.cue, $0.text, $0.note] + $0.rows.flatMap { [$0.text, $0.note] } } + labels).joined(separator: "\n") }
}

@MainActor @Suite struct PlaythroughTests {
    let c = Situations.shared
    /// Which line is wanted, by name.
    private func want(_ m: Moment) -> String { m.names[m.wanted[0]]! }
    private func right(_ m: Moment, _: Int) -> Caught { .line(want(m), isBuilt: false) }
    private func fits(_ p: Page, _ o: [Option]) -> String? { p.cue == "What would you do?" ? "0" : nil }
    private func run(_ s: Player2, _ f: Family = Family(), _ work: (Playthrough) async throws -> Void) async throws -> Family { let r = Playthrough(f, stage: s); var saved = f; r.save = { saved = $0 }; try await work(r); #expect(saved == r.family, "something wasn't kept"); return r.family }

    @Test func aBeginnerIsLetGoEarlyAndStartsInTheKitchen() async throws {
        let s = Player2({ m, _ in self.want(m) == "namaste" ? .line("namaste", isBuilt: false) : m.tip == nil ? .out : .line(self.want(m), isBuilt: false) }) { p, _ in p.cue == "What would you do?" ? "lost" : nil }
        let f = try await run(s) { try await $0.visit() }
        #expect(f.hasVisited && f.standing.kind() == .some && f.standing.level("hello") == 3 && f.standing.level("well") == 2 && f.standing.level("day") == 0 && f.standing.next()[0].id == "tea")
        #expect(!s.spoken.contains { $0.line == "हिजो के गर्‍यौ?" }, "he goes on asking although nothing got through")
    }
    @Test func someoneQuickHearsAllFiveAndSkipsTheBeginning() async throws {
        let f = try await run(Player2(right)) { try await $0.visit() }
        #expect(f.standing.kind() == .quick && !["tea", "paper"].contains(f.standing.next()[0].id) && f.standing.n == 1 && f.standing.seen.isEmpty)
    }
    @Test func whoeverFollowsWithoutSpeakingIsOnlyAskedWhatWasMeant() async throws {
        let s = Player2({ m, _ in self.want(m) == "namaste" || m.tip != nil ? .line(self.want(m), isBuilt: false) : .out }, press: fits)
        let f = try await run(s) { try await $0.visit() }
        #expect(f.standing.kind() == .listener && s.moments.count < 9 && f.standing.next()[0].id == "dinner")
    }
    @Test func silenceIsNeverHeldAgainstAnyoneAndMuteIsOffered() async throws {
        let s = Player2({ _, _ in .nothing }) { p, o in o.contains { $0.id == "talk" } ? "talk" : self.fits(p, o) }
        let f = try await run(s) { try await $0.visit() }
        #expect(f.standing.kind() == .listener && f.standing.rows().map(\.note) == ["You follow it, and don't say it yet"] && s.words.contains("Would you rather not talk just now?") && s.labels.count { $0 == "Answer silently" } == 1)
        let t = Player2({ m, _ in s.isQuiet ? .nothing : .line(self.want(m), isBuilt: true) }) { _, o in o.contains { $0.id == "quiet" } ? "quiet" : nil }
        let g = try await run(t) { try await $0.visit() }; #expect(g.isQuiet && t.isQuiet && !g.standing.rows().contains { $0.note.hasPrefix("On your own") } && g.standing.rows().contains { $0.note.hasPrefix("Silently") })
    }
    /// "Nothing you can do already gets lost", says the first page of it.
    @Test func takingTheFirstVisitAgainTakesNothingAway() async throws {
        let f = try await run(Player2(right)) { try await $0.visit() }
        let g = try await run(Player2({ m, _ in m.tip == nil ? .other : .line(self.want(m), isBuilt: false) }) { p, _ in p.cue == "What would you do?" ? "lost" : nil }, f) { try await $0.visit() }
        for a in c.can { #expect(g.standing.level(a) >= f.standing.level(a), "\(a.id)") }
    }
    /// What they typed for her may be a word that's in the line already. Each word is on the table once, and once is enough.
    @Test func aWordThatComesTwiceCanStillBePutTogether() {
        let n = "नमस्ते", m = Moment(page: Page(), wanted: ["\(n) \(n)।"], names: ["\(n) \(n)।": "namaste", "पुग्यो, पुग्यो।": "full", "सन्चै छु।": "fine"], tiles: [])
        #expect(m.reads([n]) == "namaste" && m.reads(["पुग्यो"]) == "full" && m.reads(["पुग्यो", "पुग्यो"]) == "full" && m.reads(["सन्चै", "छु"]) == "fine" && m.reads(["छु"]) == nil)
    }
    /// Noise all the time: it goes on, and nothing is said about the learner.
    @Test func noiseCountsForNothing() async throws {
        let s = Player2({ _, _ in .unclear }, press: fits), f = try await run(s) { try await $0.visit() }
        #expect(f.standing.lines.values.allSatisfy { $0.lost == 0 && $0.slips == 0 && $0.said == 0 } && s.words.contains("That's on me"))
    }
    /// Six kinds of people through every scene, twenty times, with nothing on the screen or in the air that isn't theirs or the course's.
    @Test func everySceneCanBePlayedByAnyone() async throws {
        let have = Set(c.theirs.values.map(\.ne) + c.lines.values.map(\.ne) + Sight.all.map(\.ne))
        for (k, hears) in ([right, { m, n in n < 2 ? .other : self.right(m, n) }, { _, _ in .nothing }, { _, n in n % 2 == 0 ? .unclear : .other }, { m, n in m.tip == nil ? .out : self.right(m, n) }, { m, _ in m.reads(Item.split(m.wanted[0])).map { .line($0, isBuilt: true) } ?? .other }] as [(Moment, Int) -> Caught]).enumerated() {
            var f = Family(); var all = Set<String>()
            f = try await run(Player2(hears, press: fits), f) { try await $0.visit() }
            for i in 0..<20 {
                let o = f.standing.next()[0], s = Player2(hears, press: fits); s.sight = i % 2 == 0 ? nil : Sight.all[i % Sight.all.count]; all.insert(o.id)
                #expect(!f.standing.why(o).contains("{")); let known = f.kin.count
                f = try await run(s, f) { try await $0.play(c[o.id]!) }
                #expect(f.standing.seen.last == o.id && s.asked == f.kin.count - known, "learner \(k), \(o.id)")
                for x in s.spoken { let l = x.line == "नमस्ते ममी।" ? "नमस्ते।" : x.line; #expect(have.contains(l), "\(l)"); #expect(Voices.shared.clip(x.line, only: x.role) != nil || Sight.all.contains { $0.ne == x.line }, "\(x)") }
                #expect(!s.words.contains("{") && !s.words.contains("  "))
            }
            #expect(all.count > 2, "learner \(k) only ever sees \(all)")
        }
    }
    @Test func helloGoesWithTheirOwnWordAndNobodyElses() async throws {
        let s = Player2(right); var f = try await run(s) { try await $0.play(c["tea"]!) }
        #expect(s.asked == 1 && s.moments[0].wanted == ["नमस्ते ममी।"] && f.kin["mother"]?.word == "mami")
        let p = Player2(right); p.kin = Relation(who: "uncle", word: "Ramesh Ji"); f = try await run(p, f) { try await $0.play(c["paper"]!) }
        #expect(p.moments[0].wanted == ["नमस्ते Ramesh Ji."] && !p.spoken.contains { $0.line.contains("ममी") } && Set(p.moments[0].names.filter { $0.value == "namaste" }.keys) == ["नमस्ते Ramesh Ji.", "नमस्ते।"])
        let n = Player2(right); n.kin = Relation(who: "nobody"); _ = try await run(n) { try await $0.play(c["tea"]!) }; #expect(n.moments[0].wanted == ["नमस्ते।"])
        let x = Player2(right); _ = try await run(x, f) { try await $0.play(c["shop"]!) }; #expect(x.asked == 0 && x.moments[0].wanted == ["नमस्ते।"], "a stranger gets a relative's word")
    }
    /// With the camera the word is what stands in front of them, and any other word is wrong.
    @Test func theCameraDecidesTheWord() async throws {
        let book = Sight.all.first { $0.ne != "चिया" }!, s = Player2(right); s.sight = book; let f = try await run(s) { try await $0.play(c["child"]!) }, m = try #require(s.moments.last)
        #expect(m.wanted == [book.ne] && m.names[book.ne] == "tea" && m.names["चिया।"] == nil && f.standing.at("tea") == 2 && s.words.contains("That's \(book.ne)"))
        let n = Player2(right); _ = try await run(n) { try await $0.play(c["child"]!) }; #expect(n.moments.last?.wanted == ["चिया।"] && n.looks.contains("tea-near"))
    }
    /// Taking the first visit again is how someone skips ahead. It never takes anything away.
    @Test func skippingAheadLosesNothing() async throws {
        var f = Family(); f.standing.note("namaste", .alone, in: "tea"); f.standing.note("namaste", .alone, in: "shop"); f.standing.finish("tea"); f.hasVisited = true
        let g = try await run(Player2(right), f) { try await $0.visit() }
        #expect(g.standing.level("hello") == 4 && g.standing.level("past") == 3 && g.standing.seen == ["tea"])
    }
    /// A save from build 18 knows nothing of the scenes.
    @Test func anOlderSaveOpens() throws {
        let f = try JSONDecoder().decode(Family.self, from: Data(#"{"wish":{"people":[{"who":"grandmother"}],"asked":["people"],"words":""},"callword":"bajai","passed":[1]}"#.utf8))
        #expect(!f.hasVisited && f.kin.isEmpty && f.standing == Standing() && f.callword == "bajai" && f.wish.lead?.who == "grandmother")
    }
    @Test func aRowOfTilesAlwaysHoldsTheAnswer() async throws {
        let s = Player2(right); _ = try await run(s) { for x in self.c.list { try await $0.play(x) } }
        for m in s.moments { let w = Item.split(m.wanted[0]); #expect(w.allSatisfy { x in m.tiles.contains { $0[0] == x } } && m.tiles.allSatisfy { !$0[1].isEmpty } && Set(m.tiles.map { $0[0] }).count == m.tiles.count && m.tiles.count < 9); #expect(m.reads(w) == want(m)) }
    }
}
