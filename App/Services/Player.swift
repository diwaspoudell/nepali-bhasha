import AVFoundation
import NepaliCore
import QuartzCore

/// Everything you hear: the voices, one line at a time, and small sounds.
@MainActor
final class Player {
    static let shared = Player()
    /// Right here, or from the person beside you.
    enum Way { case near, beside }
    private struct Clip { var sound: AVAudioPCMBuffer, loudness: [Float], seconds: Double }
    private let engine = AVAudioEngine(), voice = AVAudioPlayerNode(), pace = AVAudioUnitTimePitch(), tone = AVAudioUnitEQ(numberOfBands: 2), knocks = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!, low = AVAudioFormat(standardFormatWithSampleRate: Knock.rate, channels: 1)!
    private var clips: [URL: Clip] = [:], turn = 0, now: Clip?, began = 0.0, delay = 0.0, speed = 1.0, isListening = false
    /// Tests and pictures don't wait for speech.
    var isSilent = false
    /// On mute, the phone's own silent switch counts, because someone who can't talk may be sitting in a quiet train. Headphones still play.
    var isDiscreet = false { didSet { guard isDiscreet != oldValue, !isListening else { return }; stop(); nonisolated(unsafe) let e = engine; Audio.later { e.pause() } } }

    private init() {
        for n in [voice, pace, tone, knocks] as [AVAudioNode] { engine.attach(n) }
        engine.connect(voice, to: pace, format: format); engine.connect(pace, to: tone, format: format); engine.connect(tone, to: engine.mainMixerNode, format: format)
        tone.bands[0].filterType = .highPass; tone.bands[1].filterType = .lowPass; sounding(.near)
        engine.connect(knocks, to: engine.mainMixerNode, format: low)
    }

    /// Whether there's a recording of this line.
    func has(_ line: String, as role: Voices.Role) -> Bool { Voices.shared.clip(line, role) != nil }
    /// Returns when the line has been said, or straight away if there is no recording of it or something else is said.
    @discardableResult
    func say(_ line: String, as role: Voices.Role = .you, slowly: Bool = false, way: Way = .near) async -> Bool {
        stop(); let me = turn; sounding(way)
        guard let u = Voices.shared.clip(line, role), let c = clips[u] ?? load(u) else { return false }
        clips[u] = c; speed = slowly ? 0.74 : 1; return await play(c, me)
    }
    /// Sound that was only just made, for a line nobody recorded. `rate` is how many numbers make a second.
    @discardableResult
    func say(_ sound: [Float], rate: Double) async -> Bool {
        stop(); let me = turn; sounding(.near)
        guard let f = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1), let b = AVAudioPCMBuffer(pcmFormat: f, frameCapacity: AVAudioFrameCount(sound.count)), let d = b.floatChannelData else { return false }
        b.frameLength = b.frameCapacity; sound.withUnsafeBufferPointer { d[0].update(from: $0.baseAddress!, count: sound.count) }
        guard let c = clip(b) else { return false }
        speed = 1; return await play(c, me)
    }
    private func play(_ c: Clip, _ me: Int) async -> Bool {
        pace.rate = Float(speed)
        if await start(), turn == me { voice.scheduleBuffer(c.sound, at: nil, options: .interrupts, completionHandler: nil); voice.play() }
        let late = isSilent ? 0 : await Audio.run { AVAudioSession.sharedInstance().outputLatency } // a tenth of a second and more with wireless headphones
        guard turn == me else { return true }
        now = c; delay = late; began = CACurrentMediaTime()
        let length = isSilent ? 0.35 : c.seconds / speed + 0.06 + late
        while CACurrentMediaTime() - began < length, turn == me, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(30)) }
        if turn == me { now = nil; if Task.isCancelled { stop() } }
        return true
    }
    private func sounding(_ w: Way) {
        let (from, to, loud): (Float, Float, Float) = switch w { case .beside: (170, 4200, -6); case .near: (20, 20000, 0) }
        tone.bands[0].frequency = from; tone.bands[1].frequency = to; for b in tone.bands { b.bypass = w == .near }; tone.globalGain = loud
    }
    /// The app goes behind something else. iOS takes the sound then, so it's begun afresh afterwards.
    func rest() { stop(); nonisolated(unsafe) let e = engine; Audio.later { e.pause() } }
    func stop() { turn += 1; now = nil; if voice.isPlaying { voice.stop() } }

    /// 0 to 1: how open a mouth saying this would be right now, when the sound reaches the ear and not when it leaves the app.
    var mouth: Float {
        guard let now, !now.loudness.isEmpty else { return 0 }
        let i = Int((max(0, CACurrentMediaTime() - began - delay) * speed + 0.03) / 0.02); return now.loudness.indices.contains(i) ? now.loudness[i] : 0
    }

    func knock(_ k: Knock) { guard !isSilent, !isListening, let b = buffer(k.sound()) else { return }; Task { if await start() { knocks.scheduleBuffer(b, completionHandler: nil); knocks.play() } } }

    /// The microphone needs the room to itself.
    func pauseForListening() { stop(); isListening = true; nonisolated(unsafe) let e = engine; Audio.later { e.pause() } }
    func resume() { isListening = false }

    /// Never on the main thread: iOS may hold on to the sound for a while after the camera.
    private func start() async -> Bool {
        guard !isListening else { return false }
        if engine.isRunning { return true }
        nonisolated(unsafe) let e = engine; let discreet = isDiscreet
        let ok = await Audio.run { () -> Bool in
            if e.isRunning { return true }
            Audio.use(discreet ? .ambient : .playback, options: .mixWithOthers); do { try e.start(); return true } catch { return false }
        }
        if isListening { Audio.later { e.pause() }; return false }
        return ok && engine.isRunning
    }
    private func buffer(_ x: [Float]) -> AVAudioPCMBuffer? {
        guard let b = AVAudioPCMBuffer(pcmFormat: low, frameCapacity: AVAudioFrameCount(x.count)), let d = b.floatChannelData else { return nil }
        b.frameLength = b.frameCapacity; x.withUnsafeBufferPointer { d[0].update(from: $0.baseAddress!, count: x.count) }; return b
    }
    private func load(_ u: URL) -> Clip? {
        guard let f = try? AVAudioFile(forReading: u), let raw = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)), (try? f.read(into: raw)) != nil else { return nil }
        return clip(raw)
    }
    private func clip(_ raw: AVAudioPCMBuffer) -> Clip? {
        guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(Double(raw.frameLength) * format.sampleRate / raw.format.sampleRate) + 64), let c = AVAudioConverter(from: raw.format, to: format) else { return nil }
        nonisolated(unsafe) var given = false; nonisolated(unsafe) let source = raw
        c.convert(to: out, error: nil) { _, s in if given { s.pointee = .endOfStream; return nil }; given = true; s.pointee = .haveData; return source }
        guard out.frameLength > 0, let d = out.floatChannelData?[0] else { return nil }
        let n = Int(format.sampleRate * 0.02), a = stride(from: 0, to: Int(out.frameLength) - n, by: n).map { i -> Float in var v: Float = 0; for j in stride(from: i, to: i + n, by: 4) { v += d[j] * d[j] }; return (v / Float(n / 4)).squareRoot() }
        let top = max(a.max() ?? 1, 0.0001)
        return Clip(sound: out, loudness: a.map { max(0, min(1, ($0 / top - 0.1) * 1.9)) }, seconds: Double(out.frameLength) / format.sampleRate)
    }
}
