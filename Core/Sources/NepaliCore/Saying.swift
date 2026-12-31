import Foundation

/// Says an English line in Nepali with a small model that learned it from talk at home (tools/small). This is everything around the model: English into its pieces, the search for the best line, and pieces back into Nepali.
/// tools/small/export.py writes the pieces, and the tests compare both sides.
public final class Saying: @unchecked Sendable { // nothing here changes once it's read
    struct File: Decodable { var en: [Piece], ne: [String]; struct Piece: Decodable { let text: String, id: Int; init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); text = try c.decode(String.self); id = try c.decode(Int.self) } } }
    static let end = 2, unknown = 3
    private let rank: [String: Int], id: [Int], ne: [String], head: [Int]
    public static let shared: Saying = { do { return try Saying(Data(contentsOf: Bundle.module.url(forResource: "saying", withExtension: "json")!)) } catch { fatalError("saying.json can't be read: \(error)") } }()
    init(_ d: Data) throws {
        let f = try JSONDecoder().decode(File.self, from: d); ne = f.ne; id = f.en.map(\.id); var r: [String: Int] = [:]; r.reserveCapacity(f.en.count)
        for (i, p) in f.en.enumerated() where r[p.text] == nil { r[p.text] = i }; rank = r; head = ["eng_Latn", "npi_Deva"].map { t in f.en.first { $0.text == t }!.id }
    }
    /// The numbers of an English line. The pair of pieces that comes first in the list is joined first, again and again.
    public func numbers(_ english: String) -> [Int64] {
        let t = "\u{2581}" + english.precomposedStringWithCompatibilityMapping.split(whereSeparator: \.isWhitespace).joined(separator: "\u{2581}"); var p = t.unicodeScalars.map { String($0) }
        while p.count > 1 {
            var best = Int.max, at = -1; for i in 0..<(p.count - 1) { if let r = rank[p[i] + p[i + 1]], r < best { best = r; at = i } }
            guard at >= 0 else { break }; p[at] += p.remove(at: at + 1)
        }
        return (head + p.map { rank[$0].map { id[$0] } ?? Self.unknown } + [Self.end]).map(Int64.init)
    }
    func text(_ i: [Int]) -> String { i.filter { $0 > 3 }.map { ne[$0] }.joined().replacing("\u{2581}", with: " ").trimmingCharacters(in: .whitespaces).replacing(#/\s+([।?!,])/#) { String($0.output.1) } }

    /// The search: the four best beginnings go on side by side, and the best few whole lines come back. `next` gets the last piece of each, and which of the former ones each goes on from, and gives how likely every next piece is, one row after the other.
    public func best(beams: Int = 4, most: Int = 35, ways: Int = 4, next: (_ last: [Int64], _ from: [Int64]) throws -> [Float]) rethrows -> [String] {
        var live: [(score: Float, seq: [Int])] = [(0, [2])], from: [Int64] = [0], done: [(score: Float, seq: [Int])] = []
        for _ in 0..<most {
            let p = try next(live.map { Int64($0.seq.last!) }, from), n = p.count / live.count; var top: [(Float, Int)] = [] // the best few of all, best first
            p.withUnsafeBufferPointer { p in for r in live.indices { let s = live[r].score; for c in 0..<n { let x = p[r * n + c] + s; if top.count < 2 * beams + 3 || x > top.last!.0 { let at = top.firstIndex { $0.0 < x } ?? top.count; top.insert((x, r * n + c), at: at); if top.count > 2 * beams + 3 { top.removeLast() } } } } }
            var new: [(score: Float, seq: [Int])] = []; from = []
            for (x, i) in top {
                let s = live[i / n].seq + [i % n]; if (1...3).contains(where: { Self.isStuck(s, $0) }) { continue }
                if i % n == Self.end { done.append((x / Float(s.count), s)) } else if new.count < beams { new.append((x, s)); from.append(Int64(i / n)) }
            }
            if new.isEmpty { break }; live = new
            if done.count >= beams, done.map(\.score).max()! > live[0].score / Float(live[0].seq.count) { break }
        }
        if done.isEmpty { return [text(live[0].seq)] }
        return done.enumerated().sorted { ($1.element.score, $0.offset) < ($0.element.score, $1.offset) }.prefix(ways).map { text($0.element.seq) }
    }
    /// बिस्तारै बिस्तारै is fine, three times is stuck.
    private static func isStuck(_ s: [Int], _ n: Int) -> Bool { let c = s.count; return c > 3 * n && s[(c - n)...] == s[(c - 2 * n)..<(c - n)] && s[(c - 2 * n)..<(c - n)] == s[(c - 3 * n)..<(c - 2 * n)] }
}
