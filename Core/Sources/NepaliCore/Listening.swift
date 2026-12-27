import Foundation

/// Decides when someone has finished speaking, from how loud each short stretch of sound is. Everything is measured against the room and the speaker's own voice:
/// build 20 went by fixed numbers, so it stopped a quiet voice after four seconds, called a very quiet one silence, and took a pause for breath for the end.
/// tools/meaning/pauses.py tries it on sentences with pauses, from loud to a phone held far away.
public struct Endpoint: Sendable {
    private var peak = 0.0, room = 1.0, quiet = 0.0, heard = 0.0, spoken = 0.0
    public init() {}
    /// Whether anyone has said anything so far.
    public var hasVoice: Bool { spoken > 0.12 }
    /// A short pause after they said something: perhaps they're done, perhaps they go on. Worth thinking about an answer already.
    public var mayBeOver: Bool { hasVoice && spoken > 0.3 && quiet > 0.5 }

    /// Give it the loudness of the next stretch and how long it lasted. True when it's time to stop.
    public mutating func add(_ level: Double, seconds: Double) -> Bool {
        heard += seconds
        // the room is the quietest it has been, and it may slowly get louder
        room = heard < 0.5 || level < room ? min(room, level) : min(max(room, 0.00001) * pow(1.01, seconds / 0.046), level)
        peak = max(peak * pow(0.998, seconds / 0.046), level)
        let line = max(0.0008, peak > room * 5 ? min(room * 2, peak * 0.4) : room * 2.5, peak * 0.1)
        if level > line { spoken += seconds; quiet = 0 } else { quiet += seconds }
        // whoever is telling something longer gets a longer pause, and nobody is stopped while they've just begun
        return hasVoice && quiet > (spoken > 2.5 ? 1.7 : 1.3) || heard > 20 || !hasVoice && heard > 6 && quiet > 0.3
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
