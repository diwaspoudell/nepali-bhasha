import Foundation

/// Which line was it? This time from AI4Bharat's Nepali model, which has heard thousands of people speak, so a line needs only its text and no stored voice.
/// The model turns a recording into how likely each piece of Nepali writing is in each moment. Everything around it is here, so it can be tested without a phone.
/// It tells lines apart. It can't tell a well-said line from a badly said one, so nothing here judges pronunciation.
public enum Catching {
    /// The sound as the model wants it: 80 bands, 100 times a second, one band after the other.
    public struct Bands: Sendable, Equatable { public var values: [Float], frames: Int }

    static let count = 80, hop = 160, wide = 400

    /// Which steps of the spectrum each band takes, and how much of each. The spacing is even up to 1 kHz and grows by ratio above it, as in the model's training.
    static let bands: [(from: Int, share: [Double])] = {
        let low = 200.0 / 3, bend = 1000 / low, ratio = log(6.4) / 27
        func mel(_ f: Double) -> Double { f < 1000 ? f / low : bend + log(f / 1000) / ratio }
        func hertz(_ m: Double) -> Double { m < bend ? m * low : 1000 * exp(ratio * (m - bend)) }
        let top = mel(Ear.rate / 2), at = (0...count + 1).map { hertz(top * Double($0) / Double(count + 1)) }, step = Ear.rate / Double(Ear.size)
        return (0..<count).map { m in
            let a = at[m], b = at[m + 1], c = at[m + 2], from = Int((a / step).rounded(.up)), to = min(Ear.size / 2, Int((c / step).rounded(.down)))
            return (from, (from...max(from, to)).map { let f = Double($0) * step; return max(0, min((f - a) / (b - a), (c - f) / (c - b))) * 2 / (c - a) })
        }
    }()
    static let window: [Double] = (0..<wide).map { 0.5 - 0.5 * cos(2 * Double.pi * Double($0) / Double(wide - 1)) }

    /// Nil for less than a tenth of a second of sound.
    public static func bands(of x: [Float]) -> Bands? {
        let n = x.count / hop; guard n > 9 else { return nil }
        var logs = [[Double]](repeating: [Double](repeating: 0, count: n), count: count)
        var re = [Double](repeating: 0, count: Ear.size), im = re
        for t in 0..<n {
            for i in 0..<Ear.size { re[i] = 0; im[i] = 0 }
            let start = t * hop - wide / 2
            for i in 0..<wide where x.indices.contains(start + i) { re[i] = (Double(x[start + i]) - (start + i > 0 ? 0.97 * Double(x[start + i - 1]) : 0)) * window[i] }
            Ear.fft(&re, &im)
            for m in 0..<count {
                var v = 0.0; let b = bands[m]
                for (k, s) in b.share.enumerated() { let i = b.from + k; v += (re[i] * re[i] + im[i] * im[i]) * s }
                logs[m][t] = log(v + 0x1p-24)
            }
        }
        var out: [Float] = []; out.reserveCapacity(count * n)
        for row in logs {
            let mean = row.reduce(0, +) / Double(n), spread = (row.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(n - 1)).squareRoot() + 1e-5
            for v in row { out.append(Float((v - mean) / spread)) }
        }
        return Bands(values: out, frames: n)
    }

    /// What the model answered: for each moment, how likely each piece of writing is, as a logarithm. The last piece is silence.
    public struct Trace: Sendable {
        let logs: [Float], pieces: Int, best: [Float], loudest: [Float]
        public var moments: Int { best.count }
        public init(logs: [Float]) {
            let pieces = Pieces.shared.all.count + 1
            let rows = (0..<logs.count / pieces).map { logs[$0 * pieces..<($0 + 1) * pieces] }
            self.logs = logs; self.pieces = pieces; best = rows.map { $0.max()! }; loudest = rows.map { $0.dropLast().max()! }
        }
        /// What it costs to say that nobody spoke.
        var silence: Double { best.indices.reduce(0) { $0 + Double(best[$1] - logs[$1 * pieces + pieces - 1]) } }
        /// Next to the likeliest piece of that moment, which counts as 1.
        func at(_ t: Int, _ piece: Int) -> Double { exp(Double((piece == Pieces.anything ? loudest[t] : logs[t * pieces + piece]) - best[t])) }
    }

    /// The writing the model knows, in its own pieces of one to a few letters.
    public struct Pieces: Sendable {
        /// One piece at one place in a line.
        struct Part: Sendable, Equatable { var piece: Int, from: Int, to: Int }
        /// Stands for a word the model can't write, like a name typed in Latin letters. Any speech will do there.
        static let anything = -1
        let all: [String], ids: [String: [Int]], longest: Int
        public static let shared: Pieces = {
            guard let u = Bundle.module.url(forResource: "pieces", withExtension: "txt"), let t = try? String(contentsOf: u, encoding: .utf8) else { fatalError("pieces.txt can't be read") }
            return Pieces(t.split(separator: "\n").map(String.init))
        }()
        init(_ all: [String]) { self.all = all; ids = Dictionary(grouping: all.indices) { Self.plain(all[$0]) }; longest = ids.keys.map(\.unicodeScalars.count).max() ?? 1 }

        /// One spelling for what sounds the same in Nepali: long and short i and u, the three s, and with or without the nasal mark. People write दाइ and दाई, and so does the model.
        static func plain(_ s: String) -> String {
            var out = String.UnicodeScalarView()
            for u in s.unicodeScalars { switch u { case "ई": out.append("इ"); case "ी": out.append("ि"); case "ऊ": out.append("उ"); case "ू": out.append("ु"); case "श", "ष": out.append("स"); case "ँ", "ं": break; default: out.append(u) } }
            return String(out)
        }
        /// Every way to put a line together from the pieces, how long it is that way, and how many letters of it the model can write.
        /// Marks like ? have no sound, and would leave the line without a score.
        func parts(of line: String) -> (parts: [Part], end: Int, letters: Int) {
            let bare = line.replacing("[।?!,.\u{200c}\u{200d}]", "").replacing(#"\s+"#, " ").trimmingCharacters(in: .whitespaces)
            var out: [Part] = [], end = 0, letters = 0
            for word in bare.split(separator: " ") {
                let s = Array(Self.plain("▁" + word).unicodeScalars); var ways: [Part] = [], reached = Set([0])
                for i in s.indices where reached.contains(i) {
                    for j in i + 1...min(s.count, i + longest) {
                        var t = String.UnicodeScalarView(); t.append(contentsOf: s[i..<j])
                        for id in ids[String(t)] ?? [] { ways.append(Part(piece: id, from: end + i, to: end + j)); reached.insert(j) }
                    }
                }
                if reached.contains(s.count) { out += ways; end += s.count; letters += word.unicodeScalars.count + 1 } else { out.append(Part(piece: Self.anything, from: end, to: end + 1)); end += 1 }
            }
            // the nasal mark is a piece of its own too, and may turn up anywhere
            for id in ids[""] ?? [] where end > 0 { out += (1...end).map { Part(piece: id, from: $0, to: $0) } }
            return (out, end, max(0, letters - 1))
        }
    }

    /// How badly a line fits: how much less likely it is than the best reading of all, in total and for each of its letters. 0 is a perfect fit. Nil when it can't be said in that time.
    static func cost(_ line: String, in t: Trace, _ p: Pieces = .shared) -> (total: Double, perLetter: Double)? {
        let (parts, end, letters) = p.parts(of: line), silence = t.pieces - 1
        guard letters > 0, t.moments > 0 else { return nil }
        // every way of spreading every spelling over the moments, with silence allowed around each piece
        var rest = [Double](repeating: 0, count: end + 1), on = [Double](repeating: 0, count: parts.count), scale = 0.0; rest[0] = 1
        var into = [[Int]](repeating: [], count: end + 1); for (k, x) in parts.enumerated() { into[x.to].append(k) }
        for m in 0..<t.moments {
            let quiet = t.at(m, silence), ended = into.map { $0.reduce(0) { $0 + on[$1] } }
            var next = on
            for (k, x) in parts.enumerated() {
                // the same piece twice needs a silence in between, or it's one long piece
                let again = into[x.from].reduce(0.0) { parts[$1].piece == x.piece && $1 != k ? $0 + on[$1] : $0 } + (x.from == x.to ? on[k] : 0)
                next[k] = (on[k] + rest[x.from] + max(0, ended[x.from] - again)) * t.at(m, x.piece)
            }
            for i in rest.indices { rest[i] = (rest[i] + ended[i]) * quiet }
            on = next
            let top = max(rest.max()!, on.max() ?? 0); guard top > 0 else { return nil }
            scale += log(top); for i in rest.indices { rest[i] /= top }; for k in on.indices { on[k] /= top }
        }
        let v = rest[end] + into[end].reduce(0) { $0 + on[$1] }
        return v > 0 ? (-log(v) - scale, (-log(v) - scale) / Double(letters)) : nil
    }

    /// The line asked for may cost this much for each letter. Another line has to fit better before anyone is told that they said it.
    /// Set on 260 recordings of Nepali speakers and checked on 400 others: HANDOFF.md has the numbers.
    static let limit = 2.5, limitForOthers = 1.75

    /// The lines that fit, best first.
    static func rank(_ lines: some Sequence<String>, in t: Trace) -> [(line: String, total: Double, perLetter: Double)] {
        lines.compactMap { l in cost(l, in: t).map { (l, $0.total, $0.perLetter) } }.sorted { ($0.1, $0.0) < ($1.1, $1.0) }
    }
    /// Was it the line asked for, one of the others, or nothing that anyone here knows?
    public static func judge(_ t: Trace, wanted: String, among lines: some Sequence<String>) -> Ear.Heard {
        let r = rank(Set(lines).union([wanted]), in: t), mine = r.first { $0.line == wanted }
        guard let best = r.first else { return .nothing }
        // a hiss or a hum can pass for a short word, so a short one has to be likelier than nobody speaking
        if best.line.unicodeScalars.count < 9, best.total > t.silence { return .nothing }
        // two lines can sound the same, or nearly: then it was the one asked for
        if let mine, mine.perLetter <= limit, mine.total - best.total < 0.5 { return .right }
        return best.perLetter <= limitForOthers && best.line != wanted ? .other(best.line, clearly: (mine?.perLetter ?? .infinity) > limit) : .nothing
    }
}
