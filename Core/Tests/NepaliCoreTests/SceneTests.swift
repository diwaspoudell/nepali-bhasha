import Foundation
import Testing
@testable import NepaliCore

/// The same small random numbers as tools/export.mjs, so both sides roll the same dice.
final class Dice { var s: Int; init(_ s: Int) { self.s = s }; func roll() -> Double { s = s * 48271 % 2147483647; return Double(s) / 2147483647 } }

/// Plays a scene the way the invented learners in tools/export.mjs do, and writes down everything that happens.
@MainActor final class Bot: Stage {
    let mind: Dice, skill: Double
    var steps: [[String]] = [], fare: () -> Int = { 0 }
    /// Always types a word of its own.
    var types = false
    /// Always eats with this family.
    var host: String?
    init(_ mind: Dice, skill: Double) { self.mind = mind; self.skill = skill }
    func any(_ n: Int) -> Int { Int(mind.roll() * Double(n)) }
    func says(_ lines: [Line], _ pose: Pose?, hidingLast: Bool) { steps.append(["says"] + lines.map(\.ne)) }
    func make(_ p: Prompt) -> Said {
        let r = mind.roll(), g: Answer = p.isNew ? .helped : r < skill ? .easy : r < skill + (1 - skill) / 2 ? .helped : .missed
        let other = !p.others.isEmpty && !p.isNew && mind.roll() < 0.07 ? p.others[any(p.others.count)] : nil
        steps.append(["make", p.item?.id ?? "", p.line.ne, p.cue, p.isNew ? "1" : "0", p.hint, p.newPieces.map { $0[0] }.joined(separator: "|"), p.tiles.map { $0[0] }.joined(separator: "|"), p.lead ?? "", p.others.map(\.id).joined(separator: ","), "\(g.rawValue)", other?.id ?? ""])
        return Said(g, instead: other)
    }
    func pick(_ q: String, _ o: [Int], hint: String) -> Int {
        let i = q == "How much will you pay?" ? any(o.count) : mind.roll() < skill + 0.1 ? o.firstIndex(of: fare())! : any(o.count)
        steps.append(["pick", q, o.map(String.init).joined(separator: "|"), hint, "\(i)"]); return i
    }
    func pick(_ q: String, _ o: [String], hint: String) -> Int {
        let asked = Content.shared.seat.first { $0.asked.ne == steps.last![1] }!.asked.en, i = mind.roll() < skill + 0.1 ? o.firstIndex(of: asked)! : any(o.count)
        steps.append(["pick", q, o.joined(separator: "|"), hint, "\(i)"]); return i
    }
    func choose(_ o: [Choice]) -> Int { let i = any(o.count); steps.append(["choose", o.map { $0.label + "/" + $0.note }.joined(separator: "|"), "\(i)"]); return i }
    func tap(_ label: String, hint: String) { steps.append(["tap", label, hint]) }
    /// Picks, isn't sure, has no word for them, or types a word of their own.
    func ask(_ q: Asking) -> String {
        let all = q.options.map(\.id) + (q.skip == nil ? [] : ["?"]) + (q.none == nil ? [] : ["-"]) + (q.canType ? ["Sanu Maa", "राजु बुवा"] : []), v = q.key == "host" && host != nil ? host! : types && q.canType ? "Sanu Maa" : all[any(all.count)]
        steps.append(["term", q.key, q.ask, q.hint, q.options.map(\.id).joined(separator: "|"), v]); return v
    }
    func pose(_ p: Pose) {}
    func changed() {}
    func pause(_ seconds: Double) {}
}

@MainActor @Suite struct SceneTests {
    struct Play: Decodable {
        struct Cell: Decodable { var s: String; init(from d: Decoder) throws { let c = try d.singleValueContainer(); s = try (try? c.decode(Int.self)).map(String.init) ?? c.decode(String.self) } }
        struct Night: Decodable { var scene: String, steps: [[Cell]], state: String, day: Int?, end: [Int]?, level: Int? }
        var seed: Int, evenings: [Night]
    }

    /// Sixteen invented learners, up to seven evenings each: every line, question, choice and price has to come in the same order.
    @Test func playsOutLikeTheMockup() async throws {
        let c = Content.shared, plays = try JSONDecoder().decode([Play].self, from: fixture("scenes.json"))
        for p in plays {
            let n = p.seed / 104729, inside = Dice(p.seed), bot = Bot(Dice(n * 7919), skill: [0.95, 0.55, 0.8, 0.25][n % 4])
            var me = Learner()
            for (v, e) in p.evenings.enumerated() {
                bot.steps = []
                var end: [Int] = []
                switch e.scene {
                case "seat":
                    let level = try await Seat(stage: bot, random: inside.roll).play()
                    #expect(level == e.level); me.begin(at: level, today: 20000)
                case "taxi":
                    #expect(me.plan().scene == "taxi")
                    let t = Taxi(learner: me, today: e.day!, stage: bot, random: inside.roll); bot.fare = { t.fare }
                    try await t.play(); me = t.learner; end = [t.fare, t.floor, t.driver, t.lost ? 1 : 0]
                    #expect(!t.verdict.isEmpty)
                default:
                    #expect(me.plan().scene == "dinner")
                    let d = Dinner(learner: me, today: e.day!, stage: bot, random: inside.roll)
                    try await d.play(); me = d.learner; end = [d.warmth, d.helpings, d.isFamily ? 1 : 0]
                }
                for (i, s) in e.steps.enumerated() {
                    let want = s.map(\.s), got = i < bot.steps.count ? bot.steps[i] : []
                    if want != got { Issue.record("learner \(n), evening \(v) (\(e.scene)), step \(i)\n wanted \(want)\n got    \(got)"); return }
                }
                try #require(bot.steps.count == e.steps.count); if let w = e.end { try #require(end == w) }
                try #require(c.items.map { String(me.strength($0.id)) }.joined() == e.state)
            }
        }
    }

    /// Whatever someone answers, a scene has to end, never crash, and never ask from memory for a line nobody taught.
    @Test func neverGetsStuck() async throws {
        for seed in 1...150 {
            let d = Dice(seed * 7907), bot = Bot(Dice(seed * 15485863 % 2147483647), skill: [0.0, 0.2, 0.5, 0.9, 1][seed % 5]); var me = Learner(), day = 100
            if seed % 3 == 0 { me.begin(at: seed % 6, today: day) }
            for _ in 0..<8 {
                bot.steps = []; var known = Set(Content.shared.items.map(\.id).filter { me.strength($0) > 0 })
                if d.roll() < 0.5 { let t = Taxi(learner: me, today: day, stage: bot, random: d.roll); bot.fare = { t.fare }; try await t.play(); me = t.learner; #expect(t.fare >= 400 && t.fare <= 1000 && (t.lost || t.fare >= t.floor)) }
                else { let t = Dinner(learner: me, today: day, stage: bot, random: d.roll); try await t.play(); me = t.learner; #expect((1...4).contains(t.helpings)) }
                #expect(bot.steps.count < 120)
                for s in bot.steps where s[0] == "make" && !s[1].isEmpty { if s[4] == "0" { #expect(known.contains(s[1]), "asked for \(s[1]) before teaching it") } else { known.insert(s[1]) } }
                day += Int(d.roll() * 12) + 1
            }
        }
    }

    /// Dinner with your own mother: nothing on screen or said treats the learner as a guest, or speaks of someone else's family.
    @Test func yourOwnMotherHasNoGuest() async throws {
        for seed in 1...40 {
            let d = Dice(seed * 6007), bot = Bot(Dice(seed * 15485863 % 2147483647), skill: 0.9); bot.host = "own"
            var me = Learner(), day = 100
            if seed % 2 == 0 { me.begin(at: 5, today: day) }
            for n in 0..<4 {
                bot.steps = []
                if n == 1 { let t = Taxi(learner: me, today: day, stage: bot, random: d.roll); bot.fare = { t.fare }; try await t.play(); me = t.learner; day += 2; continue }
                let t = Dinner(learner: me, today: day, stage: bot, random: d.roll); try await t.play(); me = t.learner
                for x in bot.steps.map({ $0.joined(separator: " ") }) + [t.look, t.verdict] where !x.hasPrefix("term host") {
                    #expect(!["partner", "friend", "guest", "Ask if you should", "walk home", "goodbye, father", " their "].contains { x.contains($0) }, "\(x)")
                    if x.hasPrefix("says") { #expect(!["हुनुहुन्छ", "नुभयो", "नुस्"].contains { x.contains($0) }, "\(x)") }
                }
                day += 2
            }
        }
    }
    /// No word for anyone before it was asked, and afterwards only this learner's own. This also covers lines that the scenes write themselves.
    @Test func usesNoWordForSomeoneBeforeAsking() async throws {
        for seed in 1...40 {
            let d = Dice(seed * 6007), bot = Bot(Dice(seed * 15485863 % 2147483647), skill: 0.9); bot.types = seed % 2 == 0
            var me = Learner(), day = 100
            if seed % 3 == 0 { me.begin(at: 4, today: day) }
            for _ in 0..<5 {
                bot.steps = []
                let before = me
                if d.roll() < 0.5 { let t = Taxi(learner: me, today: day, stage: bot, random: d.roll); bot.fare = { t.fare }; try await t.play(); me = t.learner }
                else { let t = Dinner(learner: me, today: day, stage: bot, random: d.roll); try await t.play(); me = t.learner; #expect(Kin.nepali(in: t.verdict).isSubset(of: Set(Person.allCases.flatMap { Array(Kin.nepali(in: me.address($0)?.ne ?? "")) }))) }
                func words(_ key: String, _ value: String) -> Set<String> {
                    guard let p = Person.allCases.first(where: { key.hasPrefix($0.rawValue) }) else { return [] }
                    var x = Learner(); x.setTerm(p.rawValue, value); return Kin.nepali(in: x.address(p)?.ne ?? "")
                }
                var mine = before.terms.reduce(into: Set<String>()) { $0.formUnion(words($1.key, $1.value)) }
                for s in bot.steps {
                    if s[0] == "term" { mine.formUnion(words(s[1], s[5])); continue }
                    let shown = s[0] == "make" ? s[2] + " " + s[3] + " " + s[5] + " " + s[6] : s.dropFirst().joined(separator: " ")
                    #expect(Kin.nepali(in: shown).isSubset(of: mine), "\(s)")
                }
                day += 2
            }
        }
    }
}
