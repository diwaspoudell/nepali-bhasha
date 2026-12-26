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
        let s = Player2({ m, _ in self.want(m) == "ate" ? .line("ate", isBuilt: false) : m.tip == nil ? .out : .line(self.want(m), isBuilt: false) }) { p, _ in p.cue == "What would you do?" ? "lost" : nil }
        let f = try await run(s) { try await $0.visit() }
        #expect(f.hasVisited && f.standing.kind() == .some && f.standing.level("ate") == 3 && f.standing.level("well") == 2 && f.standing.level("day") == 0 && f.standing.next()[0].id == "tea")
        #expect(!s.spoken.contains { $0.line == "हिजो के गर्‍यौ?" }, "he goes on asking although nothing got through")
    }
    @Test func someoneQuickHearsAllOfItAndSkipsTheBeginning() async throws {
        let f = try await run(Player2(right)) { try await $0.visit() }
        #expect(f.standing.kind() == .quick && !["tea", "paper"].contains(f.standing.next()[0].id) && f.standing.n == 1 && f.standing.seen.isEmpty)
    }
    @Test func whoeverFollowsWithoutSpeakingIsOnlyAskedWhatWasMeant() async throws {
        let s = Player2({ m, _ in self.want(m) == "ate" || m.tip != nil ? .line(self.want(m), isBuilt: false) : .out }, press: fits)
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
        let s = Player2({ _, _ in .unplaced(said: "हावा") }, press: fits), f = try await run(s) { try await $0.visit() }
        #expect(f.standing.lines.values.allSatisfy { $0.lost == 0 && $0.slips == 0 && $0.said == 0 } && s.words.contains("That's on me"))
    }
    /// What build 20 couldn't do. Whoever speaks Nepali answers in their own words, and every scene goes to its end with nobody asking twice and nothing whispered.
    @Test func afluentSpeakerIsNeverStopped() async throws {
        let say = ["namaste": "नमस्कार हजुर", "well": "म ठिकै छु, हजुरलाई नि", "ate": "छैन, अझै खाएको छैन", "work": "आज त बिदा हो", "did": "दिनभरि घरमै बसेँ", "how": "हजुरलाई कस्तो छ", "eat": "हजुर पनि खानुस् न", "hot": "अलि पिरो रहेछ", "more": "अलिकति दिनुस् न", "little": "अब त सक्दिनँ", "speak": "अलिअलि बोल्छु", "piro": "त्यति धेरै पिरो मन पर्दैन", "ill": "ए, के भयो आमा", "med": "सिटामोल खानुभयो", "take": "औषधि खाएर आराम गर्नुस् है", "helo": "हाई नानी", "doing": "के गरेर बसेकी", "playing": "कुन गेम हो यो", "tea": "यो त मेरो चिया हो"]
        func own(_ m: Moment, _: Int) -> Caught { let x = say[m.turn] ?? ""; return Meaning.shared.kind(of: x, in: m.turn).map { .meant($0, said: x) } ?? .unplaced(said: x) }
        let s = Player2(own), f = try await run(s) { try await $0.visit(); for x in self.c.list { try await $0.play(x) } }
        #expect(s.moments.allSatisfy { $0.tip == nil }, "someone whispered"); #expect(!s.words.contains("don't have an answer")); #expect(!s.words.contains("place it") && !s.words.contains("says it again"))
        #expect(!s.moments.contains { $0.turn == "little" }, "she got a yes, so she doesn't ask twice"); #expect(f.standing.lines.values.allSatisfy { $0.slips == 0 && $0.lost == 0 })
        #expect(s.spoken.count { $0.role == .father && $0.line == "ल, खाना खाऊ।" } > 1, "he hears that they haven't eaten")
        for x in s.spoken where x.role != .you && x.role != .passenger { #expect(Voices.shared.clip(x.line, only: x.role) != nil, "\(x.role) has no recording of \(x.line)") }
    }
    /// The line is on the screen from the start, and they say something else that makes sense: that's their own. Saying the line after it is help.
    @Test func ownWordsBesideAWhisperedLineCountAsAlone() async throws {
        let own = Player2({ m, _ in m.turn == "ill" ? .meant("care", said: "डाक्टरकहाँ जाने हो") : self.right(m, 1) }), f = try await run(own) { try await $0.play(c["ill"]!) }
        #expect(own.moments.contains { $0.turn == "ill" && $0.tip != nil } && f.standing.at("what") == 3)
        let after = Player2({ m, _ in m.turn == "ill" ? .meant("askwhat", said: "एके भयो") : self.right(m, 1) }), g = try await run(after) { try await $0.play(c["ill"]!) }; #expect(g.standing.at("what") == 2)
    }
    /// "Not well" is an answer, and he asks what's wrong and waits. The turn counts, and nobody is told that they say "I'm well".
    @Test func anotherTrueAnswerCountsWithoutClaimingTheLine() async throws {
        let s = Player2({ m, _ in m.turn == "well" ? .meant("notwell", said: "सन्चै छैन") : m.turn == "free" ? .unplaced(said: "टाउको दुख्यो") : self.right(m, 1) }), f = try await run(s) { try await $0.visit() }
        #expect(s.moments.contains { $0.turn == "free" } && f.standing.at("fine") == 3 && f.otherwise == ["fine"] && s.spoken.contains { $0.line == "ए, के भयो?" })
        let g = try await run(Player2(right), f) { try await $0.visit() }; #expect(g.otherwise.isEmpty)
        let h = try await run(Player2({ m, _ in m.turn == "well" ? .meant("fine", said: "ठिकै छु") : self.right(m, 1) }), f) { try await $0.visit() }; #expect(h.otherwise.isEmpty)
    }
    /// They said something we couldn't place and are quiet the second time. It goes on, with no quiz and nothing whispered.
    @Test func quietAfterOurMissIsNoTest() async throws {
        let s = Player2({ m, n in n == 1 ? .unplaced(said: "हावा") : .nothing }), f = try await run(s) { try await $0.visit() }
        #expect(!s.words.contains("What would you do?") && s.moments.allSatisfy { $0.tip == nil || $0.turn == "eat" } && f.standing.lines.values.allSatisfy { $0.lost == 0 && $0.slips == 0 })
    }
    /// The owner: "no one says namaste to family and constantly ask when are you coming".
    @Test func atHomeNobodySaysNamasteOrAsksWhenYouAreComing() async throws {
        let s = Player2(right); _ = try await run(s) { try await $0.visit(); for x in self.c.list where x.id != "shop" { try await $0.play(x) } }
        #expect(!s.spoken.contains { $0.line.hasPrefix("नमस्ते") || $0.line.contains("कहिले आउ") } && !s.moments.contains { self.want($0) == "namaste" })
    }
    /// She's offered food and says no: she presses her a little, as people do. Asking about medicine at once saves the next turn.
    @Test func theReactionFitsAndTheSceneFollows() async throws {
        let no = Player2({ m, _ in m.turn == "eat" ? .meant("no", said: "अहिले खान्नँ") : self.right(m, 1) }); _ = try await run(no) { try await $0.play(c["dinner"]!) }
        #expect(no.spoken.dropFirst().first { $0.role == .mother }?.line == "अलिकति!")
        let med = Player2({ m, _ in m.turn == "ill" ? .meant("askmed", said: "औषधि खानुभयो") : self.right(m, 1) }), f = try await run(med) { try await $0.play(c["ill"]!) }
        #expect(!med.moments.contains { $0.turn == "med" } && med.moments.contains { $0.turn == "take" } && f.standing.at("med") == 3 && f.standing.at("what") < 2)
    }
    /// Someone talks in long sentences that nobody here can place: it goes on at once, with a small word, and the record says nothing.
    @Test func whatCannotBePlacedStopsNobody() async throws {
        let s = Player2({ _, _ in .unplaced(said: "मेरो दाइको गाडी बाटोमा बिग्रियो नि") }), f = try await run(s) { try await $0.visit() }
        #expect(s.moments.count == c.first.turns.count + 1 && f.standing.lines.values.allSatisfy { $0.said == 0 && $0.slips == 0 && $0.lost == 0 } && s.words.contains("That's on me") && !s.words.contains("What would you do?"))
        let t = Player2({ _, _ in .unplaced(said: "हावा") }); _ = try await run(t) { try await $0.visit() }; #expect(t.moments.count <= c.first.turns.count * 2 + 1, "asked more than twice")
    }
    /// Six kinds of people through every scene, twenty times, with nothing on the screen or in the air that isn't theirs or the course's.
    @Test func everySceneCanBePlayedByAnyone() async throws {
        let have = Set(c.theirs.values.map(\.ne) + c.lines.values.map(\.ne) + Sight.all.map(\.ne))
        for (k, hears) in ([right, { m, n in n < 2 ? .other : self.right(m, n) }, { _, _ in .nothing }, { _, n in n % 2 == 0 ? .unplaced(said: "हावा") : .other }, { m, n in m.tip == nil ? .out : self.right(m, n) }, { m, _ in m.reads(Item.split(m.wanted[0])).map { .line($0, isBuilt: true) } ?? .other }] as [(Moment, Int) -> Caught]).enumerated() {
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
    /// Nobody says namaste at home. This is for a relative they don't live with, and no scene has one yet.
    @Test func helloGoesWithTheirOwnWordAndNobodyElses() async throws {
        func greets(_ id: String) -> Situation { var x = c[id]!; x.asks = true; x.turns = [c["shop"]!.turns[0]] + x.turns; return x }
        let s = Player2(right); var f = try await run(s) { try await $0.play(greets("tea")) }
        #expect(s.asked == 1 && s.moments[0].wanted == ["नमस्ते ममी।"] && f.kin["mother"]?.word == "mami")
        let p = Player2(right); p.kin = Relation(who: "uncle", word: "Ramesh Ji"); f = try await run(p, f) { try await $0.play(greets("paper")) }
        #expect(p.moments[0].wanted == ["नमस्ते Ramesh Ji."] && !p.spoken.contains { $0.line.contains("ममी") } && Set(p.moments[0].names.filter { $0.value == "namaste" }.keys) == ["नमस्ते Ramesh Ji.", "नमस्ते।"])
        let n = Player2(right); n.kin = Relation(who: "nobody"); _ = try await run(n) { try await $0.play(greets("tea")) }; #expect(n.moments[0].wanted == ["नमस्ते।"])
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
