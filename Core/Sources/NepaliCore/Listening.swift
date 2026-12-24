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
    /// The lines a recording is compared with: the one asked for and others of about its length, each with this learner's words in it, plus how they said them before.
    func candidates(for p: Prompt, _ me: Learner, in c: Content = .shared, own: [String: [Data]] = [:]) -> [String: [Ear.Shape]] {
        var out: [String: [Ear.Shape]] = [:]
        func add(_ shown: String, _ stored: [String]) {
            let s = stored.flatMap { shapes[$0] ?? [] }
            if out[shown] == nil, !s.isEmpty { out[shown] = s + (own[shown] ?? []).map(Ear.open) }
        }
        add(p.line.ne, p.heard ?? [p.line.ne])
        for i in c.items where !i.isListening && (abs(i.ne.utf16.count - p.line.ne.utf16.count) < 12 || p.others.contains { $0.id == i.id }) { add(me.mine(i.ne, in: c), me.heard(as: i.ne, in: c, voices: self)) }
        return out
    }
    /// The same for a line as the course writes it.
    func candidates(for line: String) -> [String: [Ear.Shape]] { candidates(for: Prompt(line: Line(ne: line, ro: "", en: ""), cue: ""), Learner()) }
}
