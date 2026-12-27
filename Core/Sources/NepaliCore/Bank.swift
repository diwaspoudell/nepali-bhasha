import Foundation

/// How things are said at home, a few hundred phrases by topic. The few nearest to what the learner just said go with their line, so the model has the right words at hand and still makes up its own answer.
/// The same as tools/talk/bank.py.
struct Bank: Sendable {
    let all: [[String]]
    private let small: Set<String>, ne: [Set<String>], en: [Set<String>], often: [String: Int], oftenEn: [String: Int]

    init(_ rows: [[String]], small: Set<String>, dull: Set<String>) {
        all = rows; self.small = small; ne = rows.map { Self.bits($0[1], small) }; en = rows.map { TalkRules.bag($0[0]).subtracting(dull) }
        func count(_ s: [Set<String>]) -> [String: Int] { s.reduce(into: [:]) { d, x in for k in x { d[k, default: 0] += 1 } } }
        often = count(ne); oftenEn = count(en)
    }
    /// Pieces of three letters out of each word that says something.
    private static func bits(_ s: String, _ small: Set<String>) -> Set<String> {
        var out: Set<String> = []
        for w in TalkRules.nepali(TalkRules.plain(s)) where !small.contains(w) { let u = [" "] + Array(w.unicodeScalars) + [" "]; for i in 0..<max(0, u.count - 2) { var v = String.UnicodeScalarView(); v.append(contentsOf: u[i..<i + 3]); out.insert(String(v)) } }
        return out
    }
    private static func like(_ q: Set<String>, _ x: Set<String>, _ w: (String) -> Double) -> Double {
        func s(_ k: Set<String>) -> Double { k.reduce(0) { $0 + w($1) } }
        let a = s(q), b = s(x); return s(q.intersection(x)) / ((b == 0 ? 1 : b) * (a == 0 ? 1 : a)).squareRoot()
    }
    /// None at all when nothing is near: a wrong hint is worse than none.
    func near(_ line: String, about: Set<String>, most: Int = 6, least: Double = 0.25) -> [[String]] {
        let q = Self.bits(line, small), n = Double(all.count)
        let wn = { (k: String) -> Double in log(1 + n / Double(1 + (often[k] ?? 0))) }, we = { (k: String) -> Double in log(1 + n / Double(1 + (oftenEn[k] ?? 0))) }
        var a = all.indices.map { Self.like(q, ne[$0], wn) + 0.8 * Self.like(about, en[$0], we) }, top: [String: Double] = [:]
        for i in all.indices { top[all[i][2]] = max(top[all[i][2]] ?? 0, a[i]) }
        for i in all.indices { let t = top[all[i][2]]!; if t >= least { a[i] += 0.35 * t } }
        return all.indices.sorted { a[$0] == a[$1] ? $0 < $1 : a[$0] > a[$1] }.prefix(most).filter { a[$0] >= least }.map { all[$0] }
    }
}
