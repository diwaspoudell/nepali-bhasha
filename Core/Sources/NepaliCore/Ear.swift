import Foundation

/// Works out which of a few Nepali lines someone said, on the phone itself: nothing is sent anywhere.
/// It compares the shape of the sound (13 numbers, 50 times a second) with stored voices saying each line.
public enum Ear {
    public typealias Shape = [[Double]]
    public static let rate = 16000.0
    static let size = 512, hop = 320, bands = 26, count = 13

    static let edges: [Double] = {
        func mel(_ f: Double) -> Double { 1127 * log(1 + f / 700) }
        let low = mel(90), step = (mel(7000) - low) / Double(bands + 1)
        return (0..<(bands + 2)).map { (i: Int) -> Double in
            let hz = 700 * (exp((low + step * Double(i)) / 1127) - 1)
            return hz * Double(size) / rate
        }
    }()
    static let window: [Double] = (0..<size).map { (i: Int) -> Double in 0.54 - 0.46 * cos(2 * Double.pi * Double(i) / Double(size - 1)) }
    static let cosines: [[Double]] = (0..<count).map { (k: Int) -> [Double] in
        (0..<bands).map { (m: Int) -> Double in cos(Double.pi * Double(k) * (Double(m) + 0.5) / Double(bands)) }
    }
    static let lift: [Double] = (0..<count).map { (k: Int) -> Double in (1 + 11 * sin(Double.pi * Double(k) / 22)) / 20 }

    static func fft(_ re: inout [Double], _ im: inout [Double]) {
        var j = 0
        for i in 1..<size {
            var b = size >> 1
            while j & b != 0 { j ^= b; b >>= 1 }
            j ^= b
            if i < j { re.swapAt(i, j); im.swapAt(i, j) }
        }
        var s = 2
        while s <= size {
            let half = s / 2
            for k in 0..<half {
                let a = 2 * Double.pi * Double(k) / Double(s), c = cos(a), d = -sin(a)
                var i = k
                while i < size {
                    let o = i + half, x = re[o] * c - im[o] * d, y = re[o] * d + im[o] * c
                    re[o] = re[i] - x; im[o] = im[i] - y; re[i] += x; im[i] += y; i += s
                }
            }
            s <<= 1
        }
    }

    /// Sound at 16 kHz to its shape, with the silence cut from both ends. Nil when nothing was said.
    public static func shape(of x: [Float]) -> Shape? {
        var frames: Shape = [], energy: [Double] = [], s = 0
        while s + size <= x.count {
            var re = [Double](repeating: 0, count: size), im = re, e = 0.0
            for i in 0..<size {
                let v = Double(x[s + i]), before = s + i > 0 ? Double(x[s + i - 1]) : 0
                re[i] = (v - 0.97 * before) * window[i]; e += v * v
            }
            fft(&re, &im)
            let logs: [Double] = (0..<bands).map { (m: Int) -> Double in
                let a = edges[m], b = edges[m + 1], c = edges[m + 2]
                var v = 1e-7, i = Int(a.rounded(.up))
                while Double(i) < c {
                    let p = re[i] * re[i] + im[i] * im[i], x = Double(i)
                    let share = x < b ? (x - a) / (b - a) : (c - x) / (c - b)
                    v += p * share; i += 1
                }
                return log(v)
            }
            frames.append((0..<count).map { (k: Int) -> Double in
                var v = 0.0
                for m in 0..<bands { v += logs[m] * cosines[k][m] }
                return v * lift[k]
            })
            energy.append((e / Double(size)).squareRoot())
            s += hop
        }
        guard !energy.isEmpty else { return nil }
        let sorted = energy.sorted(), n = sorted.count
        let top = sorted[n - 1 - Int(Double(n) * 0.05)], floor = sorted[Int(Double(n) * 0.1)], line = max(floor + (top - floor) * 0.12, 0.004)
        guard top >= 0.008, var a = energy.indices.first(where: { energy[$0] > line && $0 + 1 < n && energy[$0 + 1] > line }) else { return nil }
        var b = n - 1
        while b > 0, !(energy[b] > line && energy[b - 1] > line) { b -= 1 }
        guard b - a >= 8 else { return nil }
        a = max(0, a - 2); b = min(n - 1, b + 2)
        var g = Array(frames[a...b])
        for i in g.indices { g[i][0] *= 0.35 }
        for k in 0..<count {
            let column = g.map { $0[k] }, n = Double(column.count), mean = column.reduce(0, +) / n
            let spread = (column.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / n).squareRoot()
            let d = (spread == 0 ? 1 : spread) * 0.5 + 1
            for i in g.indices { g[i][k] = (g[i][k] - mean) / d }
        }
        return g
    }

    /// Each frame with how it is changing.
    static func slope(_ g: Shape) -> Shape {
        g.indices.map { i in
            let a = g[max(0, i - 2)], b = g[min(g.count - 1, i + 2)]
            return g[i] + (0..<count).map { (k: Int) -> Double in (b[k] - a[k]) * 0.8 }
        }
    }

    static func distance(_ a: Shape, _ b: Shape) -> Double {
        let n = a.count, m = b.count, wide = max(12, Double(abs(n - m) + 8), Double(max(n, m)) * 0.3)
        var p = [Double](repeating: 1e9, count: m + 1); p[0] = 0
        for i in 1...n {
            var q = [Double](repeating: 1e9, count: m + 1)
            let c = Double(i) * Double(m) / Double(n), lo = max(1, Int((c - wide).rounded(.down))), hi = Int(min(Double(m), c + wide))
            if lo <= hi {
                for j in lo...hi {
                    var d = 0.0
                    a[i - 1].withUnsafeBufferPointer { x in b[j - 1].withUnsafeBufferPointer { y in for k in 0..<x.count { let e = x[k] - y[k]; d += e * e } } }
                    d = d.squareRoot()
                    q[j] = min(p[j - 1] + 2 * d, p[j] + d, q[j - 1] + d)
                }
            }
            p = q
        }
        return p[m] / Double(n + m)
    }

    public struct Match: Sendable, Equatable { public var line: String, distance: Double }

    /// The lines from nearest to furthest.
    public static func rank(_ g: Shape, against voices: [String: [Shape]]) -> [Match] {
        let q = slope(g)
        return voices.map { line, shapes in
            let d = shapes.map { distance(q, slope($0)) }.sorted().prefix(2)
            return Match(line: line, distance: d.isEmpty ? .infinity : d.reduce(0, +) / Double(d.count))
        }.sorted { ($0.distance, $0.line) < ($1.distance, $1.line) }
    }

    public enum Heard: Equatable, Sendable {
        case right
        /// Another line, with whether it was clearly that one and not the line asked for.
        case other(String, clearly: Bool)
        case nothing
    }

    /// Was it the line asked for? Strictly means it has to be the nearest, for lines compared with many voices. Anything far from every line, or far too long or short, counts as not heard.
    public static func judge(_ g: Shape?, wanted: String, against voices: [String: [Shape]], strictly: Bool = false) -> Heard {
        guard let g, voices[wanted]?.isEmpty == false else { return .nothing }
        let r = rank(g, against: voices), best = r[0]
        let lengths = voices[best.line]!.map(\.count).sorted(), long = Double(g.count) / Double(lengths[lengths.count / 2])
        guard best.distance <= 6.3, long >= 0.4, long <= 2 else { return .nothing }
        let mine = r.first { $0.line == wanted }!
        if best.line == wanted || (!strictly && mine.distance / best.distance < 1.05) { return .right }
        return .other(best.line, clearly: mine.distance / best.distance > 1.12)
    }

    // MARK: stored shapes: a byte for each number

    public static func open(_ packed: Data) -> Shape {
        let b = [UInt8](packed)
        return stride(from: 0, to: b.count - b.count % count, by: count).map { (i: Int) -> [Double] in
            (0..<count).map { (k: Int) -> Double in (Double(b[i + k]) - 128) / 32 }
        }
    }
    public static func pack(_ g: Shape) -> Data { Data(g.joined().map { (v: Double) -> UInt8 in UInt8(max(0, min(255, (v * 32 + 128).rounded()))) }) }
}
