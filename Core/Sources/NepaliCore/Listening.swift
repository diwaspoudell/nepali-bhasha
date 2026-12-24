import Foundation

/// Decides when someone has finished speaking, from how loud each short stretch of sound is.
public struct Endpoint: Sendable {
    private var peak = 0.0, quiet = 0.0, heard = 0.0, room = 1.0
    public init() {}

    /// Someone who starts at once has no quiet room to measure, so the room never counts for more than half the loudest sound.
    /// Give it the loudness of the next stretch and how long it lasted. True when it's time to stop.
    public mutating func add(_ level: Double, seconds: Double) -> Bool {
        heard += seconds
        if heard < 0.3 { room = min(room, level) }
        peak = max(peak, level)
        quiet = level > max(0.012, min(room * 2.5, peak * 0.5), peak * 0.16) ? 0 : quiet + seconds
        return (peak > 0.02 && quiet > 0.8 && heard > 0.9) || heard > 7 || (peak < 0.02 && heard > 4)
    }
}

public extension Voices {
    /// The lines a recording is compared with: the one asked for and others of about its length, plus how this learner said them before.
    func candidates(for wanted: String, in c: Content = .shared, own: [String: [Data]] = [:]) -> [String: [Ear.Shape]] {
        var out: [String: [Ear.Shape]] = [:]
        for l in [wanted] + c.items.filter({ !$0.isListening && abs($0.ne.utf16.count - wanted.utf16.count) < 12 }).map(\.ne) {
            if let s = shapes[l] { out[l] = s + (own[l] ?? []).map(Ear.open) }
        }
        return out
    }
}
