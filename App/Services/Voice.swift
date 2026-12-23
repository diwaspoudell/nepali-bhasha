import AVFoundation
import Observation

/// Reads checked Nepali lines with the iPhone's own Nepali voice, and says so when there isn't one.
@MainActor @Observable
final class Voice {
    static let shared = Voice()
    private let synth = AVSpeechSynthesizer()
    var notice: String?

    static var nepali: AVSpeechSynthesisVoice? {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("ne") }.max { $0.quality.rawValue < $1.quality.rawValue }
    }
    static func utterance(_ text: String, slow: Bool = false) -> AVSpeechUtterance? {
        guard let v = nepali else { return nil }
        let u = AVSpeechUtterance(string: text)
        u.voice = v
        u.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.6 : 0.88)
        return u
    }
    @ObservationIgnored private var player: AVAudioPlayer?
    /// A person's recording if there is one, then the iPhone's Nepali voice.
    func say(_ text: String, slow: Bool = false) {
        if let f = Recordings.find(text), let p = try? AVAudioPlayer(contentsOf: f) {
            synth.stopSpeaking(at: .immediate)
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio); try? AVAudioSession.sharedInstance().setActive(true)
            p.enableRate = slow; p.rate = slow ? 0.65 : 1; p.play(); player = p
            return
        }
        guard let u = Self.utterance(text, slow: slow) else {
            notice = "This iPhone can't say that yet. It has no Nepali voice, and nobody has recorded this line."
            return
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        synth.stopSpeaking(at: .immediate)
        synth.speak(u)
    }

    /// Speaks when it can and stays quiet when it can't.
    func sayIfPossible(_ text: String) { if Recordings.find(text) != nil || Self.nepali != nil { say(text) } }

    private let renderer = AVSpeechSynthesizer()
    /// The voice's loudness over time, to lay beside yours.
    func shape(of text: String) async -> SoundShape? {
        if let u = Recordings.find(text), let f = try? AVAudioFile(forReading: u), let b = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)), (try? f.read(into: b)) != nil {
            return SoundShape(levels: SoundShape.levels(b), step: SoundShape.step)
        }
        guard let u = Self.utterance(text) else { return nil }
        final class Box: @unchecked Sendable { var levels: [Float] = []; var rate = 0.0; var done = false }
        let box = Box()
        return await withCheckedContinuation { c in
            renderer.write(u) { b in
                guard !box.done else { return }
                guard let p = b as? AVAudioPCMBuffer, p.frameLength > 0 else {
                    box.done = true
                    c.resume(returning: box.levels.isEmpty ? nil : SoundShape(levels: box.levels, step: SoundShape.step))
                    return
                }
                box.levels += SoundShape.levels(p)
            }
        }
    }
}

/// Loudness every 20 ms with the silence at both ends cut off.
struct SoundShape: Equatable {
    static let step = 0.02
    let levels: [Float]
    var seconds: Double { Double(levels.count) * Self.step }

    init(levels: [Float], step: Double) {
        let top = levels.max() ?? 0, gate = top * 0.12
        guard top > 0.002, let a = levels.firstIndex(where: { $0 > gate }), let b = levels.lastIndex(where: { $0 > gate }) else { self.levels = []; return }
        self.levels = levels[a...b].map { $0 / top }
    }

    static func levels(_ b: AVAudioPCMBuffer) -> [Float] {
        let hop = max(1, Int(b.format.sampleRate * step)), n = Int(b.frameLength)
        return stride(from: 0, to: n, by: hop).map { i in
            let end = min(n, i + hop); var sum: Float = 0
            for k in i..<end {
                let s: Float = if let f = b.floatChannelData { f[0][k] } else if let s16 = b.int16ChannelData { Float(s16[0][k]) / 32768 } else { 0 }
                sum += s * s
            }
            return (sum / Float(max(1, end - i))).squareRoot()
        }
    }

    func bars(_ n: Int) -> [Double] {
        guard !levels.isEmpty else { return Array(repeating: 0, count: n) }
        return (0..<n).map { i in
            let a = i * levels.count / n, b = max(a + 1, (i + 1) * levels.count / n)
            return Double(levels[a..<min(b, levels.count)].max() ?? 0)
        }
    }

    /// Beats: how many times the sound rises and falls, close to the number of syllables.
    var beats: Int {
        var n = 0, up = false
        for v in smooth { if !up, v > 0.42 { up = true; n += 1 } else if up, v < 0.24 { up = false } }
        return n
    }
    private var smooth: [Float] { levels.indices.map { i in let r = max(0, i - 2)...min(levels.count - 1, i + 2); return levels[r].reduce(0, +) / Float(r.count) } }

    /// Only what the sound shows: speed and beats. It can't tell whether a word was right.
    static func compare(you: SoundShape, voice: SoundShape) -> (close: Bool, text: String) {
        guard !you.levels.isEmpty else { return (false, "I couldn't hear you. Hold the button while you speak.") }
        let r = you.seconds / max(0.1, voice.seconds)
        if r > 1.5 { return (false, "You took longer than the voice. Run the words together a little more.") }
        if r < 0.65 { return (false, "You were quicker than the voice. Give each word its full length.") }
        if abs(you.beats - voice.beats) >= 3 { return (false, "The length fits, but the beats don't line up. Listen once more and copy the rhythm.") }
        return (true, "Your length and rhythm sit close to the voice.")
    }
}
