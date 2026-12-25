import Foundation
import Testing
@testable import NepaliCore

/// Someone invented on the other side of the screen: what they answer to each line, and which buttons they press.
@MainActor final class Learnt: CallStage {
    var hears: (YourTurn, _ tries: Int) -> CallHeard, press: (CallText, [CallChoice]) -> String?, person: String? = "partner's mother", word: String? = "aama"
    private(set) var texts: [CallText] = [], labels: [String] = [], turns: [YourTurn] = [], spoken: [(line: String, voice: CallVoice, way: CallWay)] = [], known: [Set<String>] = [], looks: [CallPicture] = []
    var family = Family(), isHeld = false
    private var last: Mine?, tries = 0
    init(_ hears: @escaping (YourTurn, Int) -> CallHeard, press: @escaping (CallText, [CallChoice]) -> String? = { _, _ in nil }) { self.hears = hears; self.press = press }
    func look(_ p: CallPicture) { looks.append(p) }
    func show(_ t: CallText) { texts.append(t) }
    func speak(_ line: String, _ v: CallVoice, _ w: CallWay, slowly: Bool) async throws { spoken.append((line, v, w)) }
    func overhear(_ lines: [(voice: CallVoice, line: String)], known k: Set<String>) async throws { known.append(k); for l in lines { spoken.append((l.line, l.voice, .far)) } }
    func room(_ isOn: Bool) {}
    func ring(_ isOn: Bool) {}
    func turn() async throws {}
    func hold(_ isOn: Bool) { isHeld = isOn }
    func choose(_ t: CallText, _ o: [CallChoice]) async throws -> String { texts.append(t); labels += o.map(\.label); #expect(!isHeld || o.isEmpty, "a page in the middle of a call"); return press(t, o) ?? o[0].id }
    func yours(_ y: YourTurn) async throws -> CallHeard { turns.append(y); if last != y.want { last = y.want; tries = 0 }; tries += 1; #expect(isHeld); return hears(y, tries) }
    func meet() async throws -> Family { var f = Family(); if let person { f.change { $0.pick(person, in: .people) } }; f.callword = word; return f }
    func pause(_ s: Double) async throws {}
    /// Everything they could have read, except their own words.
    var words: String { (texts.flatMap { [$0.small, $0.title, $0.text, $0.note, $0.theirs?.en ?? ""] } + labels).joined(separator: "\n") }
}

@MainActor @Suite struct CallTests {
    let c = Course.shared
    func right(_ y: YourTurn, _: Int) -> CallHeard { .line(y.want) }
    /// So many calls with the same learner. Gives back what each one showed.
    @discardableResult func live(_ f: inout Family, _ calls: Int, day: Int = 1, person: String? = "partner's mother", word: String? = "aama", _ hears: @escaping (YourTurn, Int) -> CallHeard, press: @escaping (CallText, [CallChoice]) -> String? = { _, _ in nil }) async throws -> [Learnt] {
        var all: [Learnt] = []
        for i in 0..<calls { let s = Learnt(hears, press: press); s.person = person; s.word = word; let x = FamilyCall(f, stage: s, day: day, isStraightOn: i > 0); #expect(try await x.run()); f = x.family; all.append(s) }
        return all
    }

    @Test func everyLineIsTheCoursesAndHasAVoice() {
        // every sentence that the course holds, however it cuts them
        let have = Set(c.units.flatMap { u in (u.say + u.hear + u.call + u.again).flatMap { [$0] + $0.sentences } }.map { $0.ne.bareNepali }), v = Voices.shared
        for m in Mine.allCases { let l = m.line(nil); #expect(have.contains(l.ne.bareNepali), "\(l.ne)"); #expect(c.units.flatMap(\.say).contains { $0.id == m.rawValue && $0.ne.bareNepali == l.ne.bareNepali }, "\(m)"); for r in [Voices.Role.you, .passenger] { #expect(v.clips[r.rawValue]?[l.ne] != nil || m == .ate, "\(l.ne) \(r)") } }
        for t in Theirs.allCases { #expect(have.contains(t.line.ne.bareNepali), "\(t.line.ne)"); for r in [Voices.Role.mother, .father] { #expect(v.clips[r.rawValue]?[t.line.ne] != nil, "\(t.line.ne) \(r)") } }
        #expect(v.clip("खाएँ।") != nil && v.clip("हेलो") != nil)
        for l in FamilyCall.start { #expect(have.contains(l.line.bareNepali)) }
    }
    @Test func theFirstCallTurnsToThemAndEndsOnAnOpenQuestion() async throws {
        var f = Family(); let s = try await live(&f, 1, right)[0]
        #expect(s.turns.map(\.want) == [.namaste, .fine] && s.turns.allSatisfy(\.isWhispered) && s.turns[0].line.ne == "नमस्ते।")
        #expect(f.calls == [CallRecord(n: 1, misses: ["namaste": 0, "sanchai_a": 0])] && f.wish.lead?.who == "partner's mother" && f.callword == "aama")
        #expect(s.words.contains("you answered twice") && s.words.contains("Have you eaten?") && s.spoken.contains { $0.line == "खाना खायौ?" })
    }
    @Test func eachOfTheFirstCallsBringsSomethingNew() async throws {
        var f = Family(); let all = try await live(&f, 9, right); var seen = Set<Mine>()
        for (i, s) in all.enumerated() { let now = Set(s.turns.map(\.want)); #expect(i >= FamilyCall.made || !now.isSubset(of: seen), "call \(i + 1)"); seen.formUnion(now) }
        #expect(seen == Set(Mine.allCases))
        // what went well is asked for bare, and what is new is whispered once
        #expect(all[1].turns.map(\.isWhispered) == [false, false, true] && all[4].turns.allSatisfy { !$0.isWhispered } && all[1].turns[0].line.ne == "नमस्ते आमा।")
        // later calls come in another order than the one before
        for i in 4..<8 { #expect(all[i].turns.map(\.want) != all[i + 1].turns.map(\.want)) }
        #expect(f.passed == [1] && all[2].known.last!.count == 4 && all[2].words.contains("nothing in it you don't know"))
        #expect(all[3].words.contains("From hello to goodbye") && all[8].words.contains("isn't ready yet"))
    }
    /// Wrong lines, tiles in the wrong order, or nothing at all: every call ends, and the next one is another.
    @Test func nobodyGetsStuck() async throws {
        for hears in [{ _, _ in .nothing }, { _, _ in .other }, { y, n in n < 3 ? .line(y.want == .fine ? .namaste : .fine) : .line(y.want) }, { y, n in n % 2 == 0 ? .line(y.want) : .nothing }] as [(YourTurn, Int) -> CallHeard] {
            var f = Family(); let all = try await live(&f, 12, hears)
            for s in all { #expect(!s.turns.isEmpty && Dictionary(grouping: s.turns, by: \.want).values.allSatisfy { $0.count <= FamilyCall.tries }) }
            #expect(f.calls.map(\.n) == Array(1...12))
        }
    }
    @Test func praiseIsOnlyForWhatHappened() async throws {
        var f = Family(); let all = try await live(&f, 6) { _, _ in .nothing }
        for s in all { for w in ["understood you", "You answered", "you answered", "Nobody helped", "whole call", "ended it yourself"] { #expect(!s.words.contains(w), "\(w)") } }
        #expect(all[1].words.contains("You listened this time.") && f.calls.allSatisfy { $0.said == 0 })
        // someone who says nothing hasn't made a mistake, and nothing is held against them
        #expect(f.practice.lines.isEmpty && f.practice.recent.isEmpty)
        var g = Family(); let few = try await live(&g, 2) { y, n in n < 3 ? .other : .line(y.want) }; #expect(!few.map(\.words).joined().contains("Nobody helped") && few[1].words.contains("It took a few tries, and she understood you."))
    }
    @Test func whatNeededHelpComesBackWithAWhisper() async throws {
        var f = Family(); try await live(&f, 1, right)
        try await live(&f, 1) { y, n in y.want == .fine && n < 3 ? .other : .line(y.want) }
        let s = try await live(&f, 1, right)[0]; #expect(s.turns.first { $0.want == .fine }!.isWhispered && !s.turns.first { $0.want == .namaste }!.isWhispered)
        let t = try await live(&f, 1, right)[0]; #expect(!t.turns.first { $0.want == .fine }!.isWhispered)
        // away for long: everything is whispered once
        let back = try await live(&f, 1, day: 9, right)[0], after = try await live(&f, 1, day: 9, right)[0]
        #expect(back.turns.allSatisfy(\.isWhispered) && back.words.contains("It's been a while") && after.turns.allSatisfy { !$0.isWhispered })
    }
    @Test func aLineThatNeverComesThroughRests() async throws {
        var f = Family(); let all = try await live(&f, 11) { y, _ in y.want == .fine ? .other : .line(y.want) }
        let asked = all.map { $0.turns.contains { $0.want == .fine } }; #expect(asked[0...2].allSatisfy { $0 } && !asked[3] && asked[4...].contains(true), "\(asked)")
        for s in all { #expect(s.turns.contains { $0.want == .namaste }) }
    }
    @Test func nothingCountsDaysAndNobodyIsNamedForThem() async throws {
        var all: [Learnt] = []
        for (person, word, she) in [("partner's mother", "mami", " she "), ("uncle", "kaka", " he "), ("cousin", "Ramesh Ji", " they "), (nil, "?", " she ")] as [(String?, String?, String)] {
            var f = Family(), i = 0; let x = try await live(&f, 6, person: person, word: word, { y, n in i += 1; return i % 3 == 0 && n < 4 ? .other : .line(y.want) }); all += x
            for s in x.dropFirst() { #expect([" she ", " he ", " they "].filter { $0 != she && s.words.replacingOccurrences(of: "When they ring", with: "").contains($0) }.isEmpty, "\(person ?? "nobody")") }
            #expect(!(x.flatMap(\.turns).map(\.line.ne) + x.flatMap(\.spoken).map(\.line)).contains { $0.contains("आमा") })
        }
        let words = all.map(\.words).joined(separator: "\n")
        for w in ["today", "tomorrow", "yesterday", "tonight", " day", "streak", "—", "–", "{", "🎉"] { #expect(!words.lowercased().contains(w), "\(w)") }
    }
    @Test func aTypedNameIsNeverPlayed() async throws {
        var f = Family(); let s = try await live(&f, 2, word: "Ramesh Ji", right)[1]; #expect(s.turns[0].line.ne == "नमस्ते Ramesh Ji." && s.turns[0].sound == "नमस्ते।" && !s.spoken.contains { $0.line.contains("Ramesh") })
        for (w, k) in [("aama", "नमस्ते आमा।"), (nil, "नमस्ते।")] as [(String?, String)] { #expect(Mine.namaste.line(Callword(w, for: c.who[0])).ne == k) }
        // every word that is on offer has a recording with the greeting
        for r in c.who { for w in r.words { let k = Callword(w.id, for: r); #expect(Voices.shared.clip(Mine.namaste.sound(k)) != nil, "\(w.ne)") } }
    }
    @Test func onMuteTheAnswerIsPutTogether() async throws {
        let w = Callword("aama", for: c.who[0]); var f = Family(); let all = try await live(&f, 7, right)
        for y in all.flatMap(\.turns) {
            let need = Item.split(y.line.ne), have = y.tiles.map { $0[0] }; #expect(Set(need).isSubset(of: Set(have)) && have.count <= 6 && Set(have).count == have.count && y.tiles.allSatisfy { !$0[1].isEmpty }, "\(y.line.ne): \(have)")
            #expect(FamilyCall.reads(need, w) == .line(y.want))
        }
        #expect(FamilyCall.reads(["छु", "सन्चै"], w) == .other && FamilyCall.reads([], w) == .nothing && FamilyCall.reads(["नमस्ते"], w) == .line(.namaste))
        #expect(all.flatMap(\.turns).contains { Item.split($0.line.ne) != $0.tiles.map { $0[0] } }, "the tiles never lie in the right order")
    }
    @Test func theModelsAnswerBecomesALine() {
        let w = Callword("aama", for: c.who[0]); func r(_ h: Ear.Heard) -> CallHeard { FamilyCall.reads(h, wanted: .fine, w) }
        #expect(r(.right) == .line(.fine) && r(.nothing) == .nothing && r(.other("नमस्ते आमा।", clearly: true)) == .line(.namaste) && r(.other("हजुर", clearly: false)) == .other)
        #expect(FamilyCall.reads(.other("नमस्ते।", clearly: true), wanted: .namaste, w) == .line(.namaste))
        #expect(FamilyCall.lines(w).count == 6 && FamilyCall.lines(nil).count == 5)
    }
    @Test func aPromiseIsAskedAboutOnce() async throws {
        var f = Family(); try await live(&f, 2, right); #expect(f.promise == "namaste")
        // straight on there was no time for it, and after a while it's asked
        let s = Learnt(right) { t, _ in t.title == "How did it go?" ? "no" : nil }, x = FamilyCall(f, stage: s, day: 2); _ = try await x.run(); #expect(s.words.contains("How did it go?") && x.family.promise == "namaste")
        let t = Learnt(right), y = FamilyCall(x.family, stage: t, day: 2); _ = try await y.run(); #expect(t.words.contains("How did it go?") && t.words.contains("all of this is for"))
        #expect(y.family.promise == "sanchai_q", "the fourth call asks for another line")
    }
    @Test func leavingInTheMiddleLosesNothing() async throws {
        struct Gone: Error {}; var f = Family(); try await live(&f, 2, right)
        final class Leaver: CallStageLeaving {}; let was = f, s = Leaver(); let x = FamilyCall(f, stage: s, day: 1); await #expect(throws: CancellationError.self) { _ = try await x.run() }; #expect(x.family.calls == was.calls)
        #expect(try JSONDecoder().decode(Family.self, from: JSONEncoder().encode(f)) == f)
    }
}
/// Leaves as soon as it's their turn.
@MainActor class CallStageLeaving: CallStage {
    func look(_ p: CallPicture) {}; func show(_ t: CallText) {}; func speak(_ l: String, _ v: CallVoice, _ w: CallWay, slowly: Bool) async throws {}; func overhear(_ l: [(voice: CallVoice, line: String)], known: Set<String>) async throws {}
    func room(_ o: Bool) {}; func ring(_ o: Bool) {}; func turn() async throws {}; func hold(_ o: Bool) {}; func choose(_ t: CallText, _ o: [CallChoice]) async throws -> String { o[0].id }
    func yours(_ y: YourTurn) async throws -> CallHeard { throw CancellationError() }; func meet() async throws -> Family { Family() }; func pause(_ s: Double) async throws {}
}
