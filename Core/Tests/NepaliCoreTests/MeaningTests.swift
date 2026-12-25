import Foundation
@testable import NepaliCore
import Testing

@Suite struct MeaningTests {
    let c = Content.shared
    private func prompt(_ id: String, knowing others: [String] = []) -> Prompt { let i = c[id]!; return Prompt(item: i, line: i.line, cue: i.ask, others: others.map { c[$0]! }) }
    private func u(_ m: String, _ sure: Double = 0.9, _ heard: String = "केही अरू") -> Understood { Understood(heard: heard, meaning: m, sure: sure) }

    @Test func everyMoveHasAMeaning() throws {
        let all = Meanings.all; #expect(Set(all.keys) == ["taxi", "dinner"])
        for i in c.items where !i.isListening && i.family != "elder" { #expect(all[i.scene]!.meanings.contains { $0.id == Prompt.meaning(of: i) }, "\(i.id) has no meaning") }
        for (s, m) in all {
            #expect(Set(m.meanings.map(\.id)).count == m.meanings.count && m.letters.count == m.meanings.count && m.question.contains("\n\(m.letters.last!): says something else"), "\(s)")
            #expect(m.meanings.allSatisfy { !$0.examples.isEmpty && ($0.you == nil) == ["lost", "other"].contains($0.id) })
        }
    }
    @Test func scoresBecomeAMeaning() {
        let m = Meanings.all["taxi"]!; var s = [Double](repeating: -12, count: m.meanings.count); s[2] = -0.1
        let r = m.understood("पाँच सय", s)!; #expect(r.meaning == "offer" && r.sure > 0.99)
        #expect(m.understood("x", [Double](repeating: -3, count: s.count))!.sure < 0.1)
        #expect(m.understood("x", [1]) == nil && m.understood("x", [Double](repeating: -.infinity, count: s.count)) == nil)
    }
    @Test func aGuessNeverDecides() {
        let p = prompt("mahango", knowing: ["kati", "bhaigo", "lwalk"])
        #expect(p.sense(of: u("soft"), in: "taxi") == .meant)
        #expect(p.sense(of: u("soft", 0.6), in: "taxi") == .unsure && p.sense(of: u("other"), in: "taxi") == .unsure && p.sense(of: u("nonsense"), in: "taxi") == .unsure)
        #expect(p.sense(of: u("walk"), in: "taxi") == .instead(c["lwalk"]!))
        #expect(p.sense(of: u("lost"), in: "taxi") == .lost)
        // a move they have no line for yet isn't made for them
        if case .aside(let a) = p.sense(of: u("offer"), in: "taxi") { #expect(a.id == "offer") } else { Issue.record("an unknown move was made") }
        // a line without an item, like telling her the fare, is only ever matched by sound
        #expect(Prompt(line: c.fare(500), cue: "").sense(of: u("offer"), in: "taxi") == .unsure)
    }
    @Test func theLineItselfCounts() {
        #expect(prompt("mahango").sense(of: u("other", 0.2, "महंगो।"), in: "taxi") == .said)
        #expect(prompt("aama").sense(of: u("greet"), in: "dinner") == .meant)
        #expect(Item.sounds(like: "भात थपौं", "भात थपौँ?") && !Item.sounds(like: "", "") && !Item.sounds(like: "मिठो", "महँगो"))
    }
    @Test func speakingPicksAMove() {
        let o = [Choice("Tell him it's too much", meaning: "soft"), Choice("Get in for 500", meaning: "yes")]
        #expect(Meanings.choice(u("yes"), among: o) == 1 && Meanings.choice(u("yes", 0.5), among: o) == nil && Meanings.choice(u("walk"), among: o) == nil)
    }
}
