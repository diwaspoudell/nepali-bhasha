import Foundation
import Testing
@testable import NepaliCore

/// The listening model's side of things, from what it answered to five recordings. `tools/traces.py` makes the answers again.
@Suite struct CatchingTests {
    struct Known: Decodable { let frames: Int, some: [[Double]] }
    let lines = ["कति?", "महँगो", "दाइ", "महँगो भयो दाइ।", "पाँच सय।", "भैगो।", "कति लिनुहुन्छ?", "अलि महँगो भयो दाइ।", "पाँच सयमा मिलाउनुस् न।", "भैगो, अर्को ट्याक्सी हेर्छु।", "आमा", "मिठो", "पुग्यो", "मिठो छ आमा।"]
    func numbers(_ name: String) throws -> [Float] { let b = [UInt8](try fixture(name)); return stride(from: 0, to: b.count - 1, by: 2).map { Float(Int16(bitPattern: UInt16(b[$0]) | UInt16(b[$0 + 1]) << 8)) } }
    func trace(_ i: Int) throws -> Catching.Trace { Catching.Trace(logs: try numbers("trace-\(i).i16").map { $0 / 100 }) }

    @Test func theSoundIsPreparedAsInTheModelsTraining() throws {
        for (i, k) in try JSONDecoder().decode([Known].self, from: fixture("bands.json")).enumerated() {
            let b = try #require(Catching.bands(of: numbers("heard-\(i).pcm").map { $0 / 32768 })); #expect(b.frames == k.frames)
            for s in k.some { #expect(abs(Double(b.values[Int(s[0]) * b.frames + Int(s[1])]) - s[2]) < 0.001) }
        }
        #expect(Catching.bands(of: [0.1, 0.2]) == nil)
    }
    @Test func picksTheLineAndTurnsDownOthers() throws {
        struct File: Decodable { struct Case: Decodable { let line: String }; let cases: [Case] }
        for (i, c) in try JSONDecoder().decode(File.self, from: fixture("speech.json")).cases.enumerated() {
            let t = try trace(i); #expect(Catching.judge(t, wanted: c.line, among: lines) == .right, "\(c.line)")
            for l in lines where l != c.line { if case .other(let o, _) = Catching.judge(t, wanted: l, among: lines) { #expect(o == c.line) } else { Issue.record("\(c.line) taken for \(l)") } }
            #expect(Catching.judge(t, wanted: "थाहा छैन।", among: ["सन्चै हुनुहुन्छ?"]) == .nothing)
        }
    }
    @Test func whenNobodySpeaksNothingIsHeard() {
        // the model leans to silence and isn't sure: a short line would be cheap by itself
        let n = 257, t = Catching.Trace(logs: (0..<50 * n).map { $0 % n == n - 1 ? -0.1 : -8 }); #expect(Catching.judge(t, wanted: "हजुर", among: ["ए"]) == .nothing)
    }
    @Test func everyLineOfTheCourseCanBeScored() {
        let c = Course.shared, p = Catching.Pieces.shared; #expect(p.all.count == 256)
        for l in c.units.flatMap({ $0.say + $0.hear + $0.call + $0.again }) where !l.ne.contains("{") { let k = p.parts(of: l.ne); #expect(k.letters > 0 && !k.parts.contains { $0.piece == Catching.Pieces.anything }, "\(l.ne)") }
        for r in c.who { for w in r.words { #expect(p.parts(of: w.ne).letters > 0, "\(w.ne)") } }
        #expect(p.parts(of: "सन्चै हुनुहुन्छ?").parts == p.parts(of: "सन्चै  हुनुहुन्छ").parts && p.parts(of: "दाइ").parts == p.parts(of: "दाई").parts)
        // a name typed in Latin letters can be anything, but a line can't be only that
        #expect(p.parts(of: "नमस्ते Ramesh.").parts.filter { $0.piece == Catching.Pieces.anything }.count == 1 && p.parts(of: "नमस्ते Ramesh.").letters == p.parts(of: "नमस्ते").letters)
    }
    @Test func aNameNobodyCanSpellStillLetsTheLineThrough() throws {
        let t = try trace(3) // said: an amount, then more
        struct File: Decodable { struct Case: Decodable { let line: String }; let cases: [Case] }
        let said = try JSONDecoder().decode(File.self, from: fixture("speech.json")).cases[3].line, words = said.split(separator: " ")
        if words.count > 1 { let named = words.dropLast().joined(separator: " ") + " Ramesh"; #expect(Catching.judge(t, wanted: named, among: lines.filter { $0 != said }) == .right) }
        #expect(Catching.cost("Ramesh", in: t) == nil && Catching.cost("नमस्ते", in: Catching.Trace(logs: [])) == nil)
    }
}
