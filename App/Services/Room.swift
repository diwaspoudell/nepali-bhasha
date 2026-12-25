import Foundation

/// The sound of a place, made on the spot: rain and an idling engine on the street, a simmering pot in the kitchen.
enum Room: Sendable {
    case street, kitchen, cabin, ride, yard, home
    static let rate = 22050.0
    private static let seconds = 14.0

    /// One stretch that can be played round and round.
    func sound() -> [Float] {
        var s = Synth(length: Int(Self.rate * Self.seconds))
        switch self {
        case .street:
            s.bed(.high, 5200, 0.012); s.bed(.low, 240, 0.1); s.engine(29, 0.05)
            for t in [3.1, 9.4] { let f = Double.random(in: 380...500); s.ring([f, f * 1.26], at: t, 0.012, .random(in: 0.28...0.58), .saw) }
        case .kitchen:
            s.bed(.band, 900, 0.012, q: 1.5); s.bed(.high, 6400, 0.005)
            for t in [2.2, 6.7, 11.3] { let f = Double.random(in: 2100...3000); s.ring([f, f * 1.51, f * 2.33], at: t, 0.012, 0.5, .sine) }
        case .cabin: s.bed(.low, 420, 0.13); s.bed(.band, 1500, 0.012)
        case .ride: s.bed(.low, 300, 0.13); s.engine(41, 0.05); s.bed(.high, 5200, 0.008)
        case .home: s.bed(.low, 650, 0.06)
        case .yard: s.bed(.low, 500, 0.03); for i in 0..<33 { s.ring([4100, 4300], at: Double(i) * 0.42, 0.004, 0.09, .sine) }
        }
        return s.x
    }
}

/// Small sounds: a tile that fits, one that doesn't, a knock on the door.
enum Knock: Sendable {
    case fits(Int), wrong, done, door, plate, good, leaving, ring, turn
    func sound() -> [Float] {
        if case .ring = self { var s = Synth(length: Int(Room.rate * 2.4)); for t in [0, 0.22, 1.5, 1.72] { s.ring([660, 880], at: t, 0.07, 0.5, .sine) }; return s.x }
        let (f, length, volume, shape): (Double, Double, Double, Synth.Shape) = switch self {
        case .fits(let n): (300 + Double(n) * 70, 0.08, 0.09, .triangle)
        case .wrong: (150, 0.12, 0.08, .triangle)
        case .done: (660, 0.12, 0.06, .sine)
        case .door: (170, 0.09, 0.2, .triangle)
        case .plate: (300, 0.16, 0.07, .triangle)
        case .good: (520, 0.12, 0.06, .sine)
        case .leaving: (90, 0.8, 0.12, .saw)
        case .turn: (196, 0.9, 0.12, .sine) // the call is yours now
        case .ring: (660, 0.1, 0.07, .sine)
        }
        var out = [Float](), phase = 0.0; let n = Int(Room.rate * length)
        for i in 0..<n { let u = Double(i) / Double(n); phase += f * pow(0.6, u) / Room.rate; out.append(Float(shape.at(phase) * volume * pow(0.0001 / volume, u))) }
        return out
    }
}

struct Synth {
    enum Shape: Sendable { case sine, triangle, saw
        func at(_ p: Double) -> Double { let u = p - p.rounded(.down); return switch self { case .sine: sin(u * 2 * .pi); case .triangle: 1 - 4 * abs(u - 0.5); case .saw: 2 * u - 1 } }
    }
    enum Kind { case low, high, band }
    var x: [Float]
    init(length n: Int) { x = [Float](repeating: 0, count: n) }

    /// Filtered noise. The end is blended into the beginning, so the loop has no seam.
    mutating func bed(_ k: Kind, _ f: Double, _ volume: Double, q: Double = 0.7) {
        let n = x.count, tail = Int(Room.rate / 2); var filter = Filter(k, f, q)
        var y = [Double](); y.reserveCapacity(n + tail); for _ in 0..<(n + tail) { y.append(filter.pass(.random(in: -1...1))) }
        for i in 0..<n { let u = i < tail ? Double(i) / Double(tail) : 1; x[i] += Float((y[i] * u.squareRoot() + (i < tail ? y[n + i] * (1 - u).squareRoot() : 0)) * volume) }
    }
    mutating func engine(_ f: Double, _ volume: Double) {
        var phase = 0.0, filter = Filter(.low, 170, 0.7)
        for i in x.indices { phase += (f + 3 * sin(Double(i) / Room.rate * 7 * 2 * .pi)) / Room.rate; x[i] += Float(filter.pass(Shape.saw.at(phase)) * volume) }
    }
    mutating func ring(_ fs: [Double], at t: Double, _ volume: Double, _ length: Double, _ shape: Shape) {
        let from = Int(t * Room.rate), n = Int(length * Room.rate); var filter = Filter(.low, shape == .saw ? 1100 : 9000, 0.7)
        for i in 0..<n where from + i < x.count {
            let s = Double(i) / Room.rate, up = min(1, s / 0.012), v = volume * up * pow(0.0001 / volume, max(0, s - 0.012) / length)
            x[from + i] += Float(filter.pass(fs.reduce(0) { $0 + shape.at($1 * s) }) * v)
        }
    }
    private struct Filter {
        var b = (0.0, 0.0, 0.0), a = (0.0, 0.0), x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0
        init(_ k: Kind, _ f: Double, _ q: Double) {
            let w = 2 * .pi * min(f, Room.rate * 0.45) / Room.rate, c = cos(w), al = sin(w) / (2 * q), a0 = 1 + al
            b = switch k { case .low: ((1 - c) / 2 / a0, (1 - c) / a0, (1 - c) / 2 / a0); case .high: ((1 + c) / 2 / a0, -(1 + c) / a0, (1 + c) / 2 / a0); case .band: (al / a0, 0, -al / a0) }
            a = (-2 * c / a0, (1 - al) / a0)
        }
        mutating func pass(_ x: Double) -> Double { let y = b.0 * x + b.1 * x1 + b.2 * x2 - a.0 * y1 - a.1 * y2; x2 = x1; x1 = x; y2 = y1; y1 = y; return y }
    }
}
