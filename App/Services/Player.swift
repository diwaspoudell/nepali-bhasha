import AVFoundation
import NepaliCore
import QuartzCore

/// Everything you hear: the voices, one line at a time, the street or the kitchen behind them, and small knocks and clicks.
@MainActor
final class Player {
    static let shared = Player()
    private struct Clip { var sound: AVAudioPCMBuffer, loudness: [Float], seconds: Double }
    private let engine = AVAudioEngine(), voice = AVAudioPlayerNode(), pitch = AVAudioUnitVarispeed(), pace = AVAudioUnitTimePitch(), room = AVAudioPlayerNode(), knocks = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!, low = AVAudioFormat(standardFormatWithSampleRate: Room.rate, channels: 1)!
    private var clips: [URL: Clip] = [:], turn = 0, now: Clip?, began = 0.0, speed = 1.0, place: Room?, fading: Task<Void, Never>?, isListening = false
    /// Tests and pictures don't wait for speech.
    var isSilent = false

    private init() {
        for n in [voice, pitch, pace, room, knocks] as [AVAudioNode] { engine.attach(n) }
        engine.connect(voice, to: pitch, format: format); engine.connect(pitch, to: pace, format: format); engine.connect(pace, to: engine.mainMixerNode, format: format)
        engine.connect(room, to: engine.mainMixerNode, format: low); engine.connect(knocks, to: engine.mainMixerNode, format: low)
        room.volume = 0
    }

    /// Returns when the line has been said, or straight away if there is no recording of it or something else is said.
    @discardableResult
    func say(_ line: String, as role: Voices.Role = .you, slowly: Bool = false, voicePitch: Double = 1) async -> Bool {
        stop(); let me = turn
        guard let u = Voices.shared.clip(line, role), let c = clips[u] ?? load(u) else { return false }
        clips[u] = c; speed = voicePitch * (slowly ? 0.74 : 1); pitch.rate = Float(voicePitch); pace.rate = slowly ? 0.74 : 1
        if start() { voice.scheduleBuffer(c.sound, at: nil, options: .interrupts, completionHandler: nil); voice.play() }
        now = c; began = CACurrentMediaTime()
        let length = isSilent ? 0.35 : c.seconds / speed + 0.06
        while CACurrentMediaTime() - began < length, turn == me, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(30)) }
        if turn == me { now = nil; if Task.isCancelled { stop() } }
        return true
    }
    func stop() { turn += 1; now = nil; if voice.isPlaying { voice.stop() } }

    /// 0 to 1: how open a mouth saying this would be right now.
    var mouth: Float {
        guard let now, !now.loudness.isEmpty else { return 0 }
        let i = Int(((CACurrentMediaTime() - began) * speed + 0.03) / 0.02); return now.loudness.indices.contains(i) ? now.loudness[i] : 0
    }

    /// The sound of where you are. Nil fades it out.
    func setting(_ r: Room?) {
        guard r != place else { return }
        place = r; fading?.cancel()
        fading = Task {
            while room.volume > 0.02 { room.volume -= 0.06; try? await Task.sleep(for: .milliseconds(30)); if Task.isCancelled { return } }
            room.stop(); room.volume = 0; guard let r, !isSilent else { return }
            let s = await Task.detached(priority: .utility) { r.sound() }.value
            guard !Task.isCancelled, let b = buffer(s), start() else { return }
            room.loop(b); room.play()
            while room.volume < 1 { room.volume = min(1, room.volume + 0.03); try? await Task.sleep(for: .milliseconds(40)); if Task.isCancelled { return } }
        }
    }
    func knock(_ k: Knock) { guard !isSilent, !isListening, let b = buffer(k.sound()), start() else { return }; knocks.scheduleBuffer(b); knocks.play() }

    /// The microphone needs the room to itself.
    func pauseForListening() { stop(); isListening = true; engine.pause() }
    func resume() { isListening = false; if place != nil, start() { room.play() } }

    /// Back from the background or a phone call: the room starts again.
    func wake() { if !isListening, place != nil, !engine.isRunning { resume() } }

    private func start() -> Bool {
        guard !isListening else { return false }
        if engine.isRunning { return true }
        let s = AVAudioSession.sharedInstance(); try? s.setCategory(.playback, mode: .default, options: .mixWithOthers); try? s.setActive(true)
        do { try engine.start(); return true } catch { return false }
    }
    private func buffer(_ x: [Float]) -> AVAudioPCMBuffer? {
        guard let b = AVAudioPCMBuffer(pcmFormat: low, frameCapacity: AVAudioFrameCount(x.count)), let d = b.floatChannelData else { return nil }
        b.frameLength = b.frameCapacity; x.withUnsafeBufferPointer { d[0].update(from: $0.baseAddress!, count: x.count) }; return b
    }
    private func load(_ u: URL) -> Clip? {
        guard let f = try? AVAudioFile(forReading: u), let raw = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)), (try? f.read(into: raw)) != nil,
              let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(Double(raw.frameLength) * format.sampleRate / f.processingFormat.sampleRate) + 64), let c = AVAudioConverter(from: f.processingFormat, to: format) else { return nil }
        nonisolated(unsafe) var given = false; nonisolated(unsafe) let source = raw
        c.convert(to: out, error: nil) { _, s in if given { s.pointee = .endOfStream; return nil }; given = true; s.pointee = .haveData; return source }
        guard out.frameLength > 0, let d = out.floatChannelData?[0] else { return nil }
        let n = Int(format.sampleRate * 0.02), a = stride(from: 0, to: Int(out.frameLength) - n, by: n).map { i -> Float in var v: Float = 0; for j in stride(from: i, to: i + n, by: 4) { v += d[j] * d[j] }; return (v / Float(n / 4)).squareRoot() }
        let top = max(a.max() ?? 1, 0.0001)
        return Clip(sound: out, loudness: a.map { max(0, min(1, ($0 / top - 0.1) * 1.9)) }, seconds: Double(out.frameLength) / format.sampleRate)
    }
}
private extension AVAudioPlayerNode { func loop(_ b: AVAudioPCMBuffer) { scheduleBuffer(b, at: nil, options: [.loops, .interrupts], completionHandler: nil) } }
