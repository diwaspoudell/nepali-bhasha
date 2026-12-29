import Foundation

/// The memory of the family. The app keeps it, not the model: every line as it was said, with who said it, who knows it, when, and in which talk.
/// Nothing is boiled down by a model, so nothing changes on the way. For the next line only what that line brings up is looked out, by meaning and by the words the two share.
/// Who may know what is a rule here: a search only sees what the one who's asking knows. The same as tools/talk/memory.py, where it was tried, and the tests compare the two.
public struct FamilyMemory: Codable, Sendable, Equatable {
    public struct Kept: Codable, Sendable, Equatable {
        /// As it was said. English is what it meant, as the model took it. One of them can be empty.
        public var ne: String, en: String
        /// "them" is the learner, otherwise somebody of the family.
        public var by: String
        public var knows: [String], day: String
        /// The talk it comes from: when that began.
        public var talk: Int
        /// The learner asked to tell nobody.
        public var secret = false
        /// Who told the others.
        public var via: String?
        /// The line as numbers, one byte each. Worked out after the talk.
        var v: Data?
    }
    public private(set) var all: [Kept] = []
    /// Far more than anybody says in years of small talks. The oldest go then.
    static let most = 4000
    public init() {}

    mutating func add(_ k: Kept) { all.append(k); if all.count > Self.most { all.removeFirst(all.count - Self.most) } }
    /// Everything somebody said or was told goes, and what they passed on. With nobody named, everything.
    mutating func forget(_ who: String?) { if let who { all = all.compactMap { k in var k = k; if k.via == who || k.by == who || k.knows == [who] { return nil }; k.knows.removeAll { $0 == who }; return k.knows.isEmpty ? nil : k } } else { all = [] } }
    /// The lines that aren't numbers yet.
    var bare: [Int] { all.indices.filter { all[$0].v == nil } }
    mutating func set(_ i: Int, _ v: [Float]) { all[i].v = Self.packed(v) }
    mutating func pass(_ i: Int, from who: String, to others: [String]) { guard !all[i].secret else { return }; all[i].knows = Array(Set(all[i].knows + others)).sorted(); all[i].via = who }
    mutating func hush(_ i: Int) { all[i].secret = true }

    // MARK: numbers

    static func packed(_ v: [Float]) -> Data { let top = max(v.map(abs).max() ?? 1, 1e-9); return Data(v.map { UInt8(bitPattern: Int8(max(-127, min(127, ($0 / top * 127).rounded())))) }) }
    /// As long as one, so that two of them multiplied say how alike they are.
    static func numbers(_ d: Data) -> [Float] { let f = d.map { Float(Int8(bitPattern: $0)) }; let n = f.reduce(0) { $0 + $1 * $1 }.squareRoot(); return n > 0 ? f.map { $0 / n } : f }
    static func dot(_ a: [Float], _ b: [Float]) -> Float { guard a.count == b.count else { return 0 }; var s: Float = 0; for i in a.indices { s += a[i] * b[i] }; return s }
}

/// How the memory is searched, and what's true for each person of the family from the start. Out of recall.json, which tools/talk/recall.py writes.
public final class Recall: @unchecked Sendable { // nothing here changes once it's read
    struct Fact: Decodable { var en, ne, v: String }
    struct File: Decodable { var model, ask, keep: String, floor, words, hub, spread, lifeFloor: Double, plain, ends: [String], asks, thinks, own, today, mine, old, heard, nothing: String, others: [String: String], any: [String], life: [String: [Fact]] }
    public static let shared: Recall = { do { return try Recall(Data(contentsOf: Bundle.module.url(forResource: "recall", withExtension: "json")!), dull: TalkRules.shared.file.dull) } catch { fatalError("recall.json can't be read: \(error)") } }()
    let file: File, any: [[Float]]
    private let plain: Set<String>, dull: Set<String>, ends: [String], asks: NSRegularExpression, thinks: NSRegularExpression, own: NSRegularExpression, today: NSRegularExpression, mine: NSRegularExpression, old: NSRegularExpression, heard: NSRegularExpression, others: [String: NSRegularExpression], life: [String: [Entry]]
    init(_ d: Data, dull: [String]) throws {
        file = try JSONDecoder().decode(File.self, from: d); let any = file.any.map { FamilyMemory.numbers(Data(base64Encoded: $0)!) }; self.any = any
        plain = Set(file.plain); self.dull = Set(dull); ends = file.ends.sorted { $0.unicodeScalars.count > $1.unicodeScalars.count }; asks = try NSRegularExpression(pattern: file.asks); thinks = try NSRegularExpression(pattern: file.thinks)
        own = try NSRegularExpression(pattern: file.own, options: [.caseInsensitive]); today = try NSRegularExpression(pattern: file.today, options: [.caseInsensitive]); mine = try NSRegularExpression(pattern: file.mine); old = try NSRegularExpression(pattern: file.old, options: [.caseInsensitive]); heard = try NSRegularExpression(pattern: file.heard, options: [.caseInsensitive])
        others = try file.others.mapValues { try NSRegularExpression(pattern: $0) }
        let (p, u, e, h) = (plain, self.dull, ends, Float(file.hub))
        life = file.life.mapValues { $0.map { f in let v = FamilyMemory.numbers(Data(base64Encoded: f.v)!); return Entry(kept: nil, en: f.en, v: v, hub: Self.near(any, v) * h, words: Self.words(f.ne + " " + f.en, e, p, u)) } }
    }
    /// What the model for the meaning is given: a line that looks for something, or one that's kept.
    public func asking(_ line: String) -> String { file.ask + line }
    public func keeping(_ k: FamilyMemory.Kept) -> String { file.keep + (k.ne.isEmpty ? k.en : k.en.isEmpty ? k.ne : "\(k.ne) (\(k.en))") }

    struct Entry {
        var kept: FamilyMemory.Kept?, isDay = false; let en: String; let v: [Float]?; let hub: Float; let words: [String]
        init(kept: FamilyMemory.Kept?, en: String, v: [Float]?, hub: Float, words: [String]) { self.kept = kept; self.en = en; self.v = v; self.hub = hub; self.words = words }
    }
    /// How near a memory is to any line at all. A part of that is taken off, or a few of them would come up for everything.
    private static func near(_ any: [[Float]], _ v: [Float]) -> Float { any.map { FamilyMemory.dot($0, v) }.reduce(0, +) / Float(max(1, any.count)) }
    func entry(_ k: FamilyMemory.Kept) -> Entry { let v = k.v.map(FamilyMemory.numbers); return Entry(kept: k, en: k.en, v: v, hub: v.map { Self.near(any, $0) * Float(file.hub) } ?? 0, words: words(k.ne + " " + k.en)) }

    /// The words of a line that say what it's about.
    func words(_ s: String) -> [String] { Self.words(s, ends, plain, dull) }
    private static func words(_ s: String, _ ends: [String], _ plain: Set<String>, _ dull: Set<String>) -> [String] {
        var out: [String] = [], now = String.UnicodeScalarView(), kind = 0
        let done = { if !now.isEmpty { let w = stem(String(now), ends); if w.unicodeScalars.count > 2, !dull.contains(w), !plain.contains(w) { out.append(w) }; now = .init() } }
        for c in s.lowercased().unicodeScalars { let k = (97...122).contains(c.value) || c == "'" ? 1 : (0x900...0x963).contains(c.value) ? 2 : 0; if k != kind { done(); kind = k }; if k > 0 { now.append(c) } }
        done(); return out
    }
    private static func stem(_ w: String, _ ends: [String]) -> String { guard w.unicodeScalars.count > 4, let e = ends.first(where: { w.hasSuffix(scalars: $0) }) else { return w }; return w.dropping(scalars: e.unicodeScalars.count) }
    private static func alike(_ a: String, _ b: String) -> Bool { a == b || min(a.unicodeScalars.count, b.unicodeScalars.count) >= 4 && (a.hasPrefix(scalars: b) || b.hasPrefix(scalars: a)) }

    /// What a line brings up, best first, and nothing when nothing is near enough. Without numbers for the line only the words count, and one rare word is then enough.
    func find(_ line: String, _ q: [Float]?, in k: [Entry], most: Int = 2, floor: Double? = nil, words weight: Double = 1, life: Double? = nil) -> [(at: Int, score: Double)] {
        guard !k.isEmpty else { return [] }
        let near = k.map { e in q.flatMap { q in e.v.map { Double(FamilyMemory.dot(q, $0) - e.hub) } } }, there = near.compactMap { $0 }, mid = there.reduce(0, +) / Double(max(1, there.count))
        var score = near.map { k.count > 2 ? (($0 ?? mid) - mid) / file.spread : 0 }
        for w in Set(words(line)) {
            let h = k.map { $0.words.contains { Self.alike(w, $0) } }, n = h.filter { $0 }.count; guard n > 0 else { continue }
            let rare = log(Double(k.count + 1) / Double(n)) / log(Double(k.count + 1)); for i in k.indices where h[i] { score[i] += weight * file.words * rare }
        }
        if let life, q != nil { for i in k.indices where k[i].kept == nil && !k[i].isDay && score[i] < life { score[i] = -9 } } // something of their own life has to fit well: a neighbour who comes for tea is no answer to "shall we go to the tea garden?"
        let best = score.indices.sorted { score[$0] == score[$1] ? $0 < $1 : score[$0] > score[$1] }, top = score[best[0]], least = q == nil ? min(floor ?? 1.5, 1.5) : floor ?? file.floor
        return best.prefix(most).filter { score[$0] >= least && score[$0] >= 0.6 * top }.map { ($0, score[$0]) }
    }
    func isQuestion(_ l: String) -> Bool { asks.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)) != nil }
    /// What they'd think of it, or what to do: for that nobody has to have been told anything.
    func isAboutAView(_ l: String) -> Bool { thinks.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)) != nil }
    private static func has(_ r: NSRegularExpression, _ l: String) -> Bool { r.firstMatch(in: l, range: NSRange(l.startIndex..., in: l)) != nil }
    /// About themselves, and nobody else is named: what they did or are doing they always know.
    func isAboutThem(_ l: String, _ who: String) -> Bool { Self.has(own, l) && !names(l, who) }
    private func names(_ l: String, _ who: String) -> Bool { ["", who].contains { others[$0].map { Self.has($0, l) } ?? false } }
    /// Something somebody could have told them, or that's about the learner. Who's at the door or whether the rice is done isn't: that they simply say.
    func couldBeTold(_ l: String, _ who: String) -> Bool { Self.has(heard, l) || names(l, who) }
    func isAboutToday(_ l: String) -> Bool { Self.has(today, l) }
    /// The learner asks about something of their own.
    func isTheirs(_ l: String) -> Bool { Self.has(mine, l) }
    /// How it used to be: their own life is then what the question is about.
    func isAboutOldDays(_ l: String) -> Bool { Self.has(old, l) }
    func life(of who: String) -> [Entry] { life[who] ?? [] }
}
