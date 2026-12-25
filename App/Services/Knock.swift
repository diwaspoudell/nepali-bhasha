import Foundation

/// Two small sounds, made on the spot: a word that was put down, and a low, soft note when it's the learner's turn.
enum Knock: Sendable {
    case fits(Int), turn
    static let rate = 22050.0
    func sound() -> [Float] {
        let (f, length, volume): (Double, Double, Double) = switch self { case .fits(let n): (300 + Double(n) * 70, 0.08, 0.09); case .turn: (196, 0.9, 0.12) }
        var out = [Float](), phase = 0.0; let n = Int(Self.rate * length)
        for i in 0..<n { let u = Double(i) / Double(n); phase += f * pow(0.6, u) / Self.rate; out.append(Float(sin(phase * 2 * .pi) * volume * pow(0.0001 / volume, u))) }
        return out
    }
}
