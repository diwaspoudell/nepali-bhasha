import Foundation
import Testing
@testable import NepaliCore

@Suite struct MeaningTests {
    /// The rules give the same kinds here as in tools/meaning/meaning.py, which is where they're measured.
    @Test func swiftAndPythonAgree() throws {
        let u = try #require(Bundle.module.url(forResource: "meaning", withExtension: "json", subdirectory: "Fixtures")), cases = try JSONDecoder().decode([[String?]].self, from: Data(contentsOf: u))
        #expect(cases.count > 800); var odd: [String] = []
        for c in cases { let g = Meaning.shared.kind(of: c[1]!, in: c[0]!); if g != c[2] { odd.append("\(c[0]!): \(c[1]!) is \(g ?? "nothing") here and \(c[2] ?? "nothing") there") } }
        #expect(odd.isEmpty, "\(odd.count): \(odd.prefix(12).joined(separator: "; "))")
    }
    /// Every turn of every scene knows what may be meant, and the course's own line is understood in each.
    @Test func everyTurnIsCovered() {
        let c = Situations.shared
        for s in [c.first] + c.list { for t in s.turns {
            let key = t.meaning; #expect(Meaning.shared.kinds[key] != nil, "\(s.id) \(key)")
            for id in t.say { #expect(Meaning.shared.kind(of: c.lines[id]!.ne, in: key) != nil, "\(id) in \(key)") }
        } }
    }
    /// The listening writes down what was said, in the recordings of the listening's own test.
    @Test func writesDownWhatWasSaid() throws {
        let u = try #require(Bundle.module.url(forResource: "trace-0", withExtension: "i16", subdirectory: "Fixtures")), d = try Data(contentsOf: u)
        let t = Catching.Trace(logs: d.withUnsafeBytes { b in (0..<d.count / 2).map { Float(Int16(littleEndian: b.loadUnaligned(fromByteOffset: $0 * 2, as: Int16.self))) / 100 } })
        print("PROBE said \(t.said)"); #expect(!t.said.isEmpty)
    }
}
