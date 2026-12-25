import AVFoundation
import NepaliCore
import QuartzCore

/// Everything you hear: the voices, one line at a time, the street or the kitchen behind them, and small knocks and clicks.
@MainActor
final class Player {
    static let shared = Player()
    private struct Clip { var sound: AVAudioPCMBuffer, loudness: [Float], seconds: Double }
    private let engine = AVAudioEngine(), voice = AVAudioPlayerNode(), pitch = AVAudioUnitVarispeed(), pace = AVAudioUnitTimePitch(), tone = AVAudioUnitEQ(numberOfBands: 2), room = AVAudioPlayerNode(), knocks = AVAudioPlayerNode()
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!, low = AVAudioFormat(standardFormatWithSampleRate: Room.rate, channels: 1)!
    private var clips: [URL: Clip] = [:], turn = 0, now: Clip?, began = 0.0, delay = 0.0, speed = 1.0, place: Room?, fading: Task<Void, Never>?, ducking: Task<Void, Never>?, isListening = false, isChanging = false
    /// Tests and pictures don't wait for speech.
    var isSilent = false
    /// On mute, the phone's own silent switch counts, because someone who can't talk may be sitting in a quiet train. Headphones still play.
    var isDiscreet = false { didSet { guard isDiscreet != oldValue, !isListening else { return }; stop(); nonisolated(unsafe) let e = engine; Audio.later { e.pause() }; if place != nil { resume() } } }

    private init() {
        for n in [voice, pitch, pace, tone, room, knocks] as [AVAudioNode] { engine.attach(n) }
        engine.connect(voice, to: pitch, format: format); engine.connect(pitch, to: pace, format: format); engine.connect(pace, to: tone, format: format); engine.connect(tone, to: engine.mainMixerNode, format: format)
        tone.bands[0].filterType = .highPass; tone.bands[1].filterType = .lowPass; sounding(.near)
        engine.connect(room, to: engine.mainMixerNode, format: low); engine.connect(knocks, to: engine.mainMixerNode, format: low)
        room.volume = 0
        // the camera, headphones and phone calls can all stop the engine. The place you're in gets its sound back afterwards
        let center = NotificationCenter.default
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { _ in Task { @MainActor in Player.shared.restart() } }
        center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main) { _ in Task { @MainActor in Player.shared.restart() } }
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { n in
            guard (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.ended.rawValue else { return }
            Task { @MainActor in Player.shared.restart() }
        }
    }

    /// Returns when the line has been said, or straight away if there is no recording of it or something else is said.
    @discardableResult
    func say(_ line: String, as role: Voices.Role = .you, slowly: Bool = false, voicePitch: Double = 1, way: CallWay = .near) async -> Bool {
        stop(); let me = turn; sounding(way)
        guard let u = Voices.shared.clip(line, role), let c = clips[u] ?? load(u) else { return false }
        clips[u] = c; speed = voicePitch * (slowly ? 0.74 : 1); pitch.rate = Float(voicePitch); pace.rate = slowly ? 0.74 : 1
        if await start(), turn == me { voice.scheduleBuffer(c.sound, at: nil, options: .interrupts, completionHandler: nil); voice.play() }
        let late = isSilent ? 0 : await Audio.run { AVAudioSession.sharedInstance().outputLatency } // a tenth of a second and more with wireless headphones
        guard turn == me else { return true }
        now = c; delay = late; began = CACurrentMediaTime(); level()
        let length = isSilent ? 0.35 : c.seconds / speed + 0.06 + late
        while CACurrentMediaTime() - began < length, turn == me, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(30)) }
        if turn == me { now = nil; level(); if Task.isCancelled { stop() } }
        return true
    }
    /// Out of a phone's small speaker across the table, from the person beside you, or right here.
    private func sounding(_ w: CallWay) {
        let (from, to, loud): (Float, Float, Float) = switch w { case .far: (520, 2700, -1); case .beside: (170, 4200, -6); case .near: (20, 20000, 0) }
        tone.bands[0].frequency = from; tone.bands[1].frequency = to; for b in tone.bands { b.bypass = w == .near }; tone.globalGain = loud
    }
    /// How long a line takes, to light its words in time.
    func length(of line: String, as role: Voices.Role) -> Double {
        guard let u = Voices.shared.clip(line, role), let c = clips[u] ?? load(u) else { return 1 }
        clips[u] = c; return isSilent ? 0.3 : c.seconds
    }
    func stop() { turn += 1; if now != nil { now = nil; level() }; if voice.isPlaying { voice.stop() } }

    /// The room steps back while someone speaks, so that every syllable is heard, and comes up again afterwards.
    private var goal: Float { now == nil ? 1 : 0.25 }
    private func level() {
        ducking?.cancel(); guard !isChanging, place != nil else { return }
        ducking = Task { if now == nil { try? await Task.sleep(for: .milliseconds(350)) }; while !Task.isCancelled, abs(room.volume - goal) > 0.02 { room.volume += (goal - room.volume) * 0.3; try? await Task.sleep(for: .milliseconds(25)) } }
    }

    /// 0 to 1: how open a mouth saying this would be right now, when the sound reaches the ear and not when it leaves the app.
    var mouth: Float {
        guard let now, !now.loudness.isEmpty else { return 0 }
        let i = Int((max(0, CACurrentMediaTime() - began - delay) * speed + 0.03) / 0.02); return now.loudness.indices.contains(i) ? now.loudness[i] : 0
    }

    /// The sound of where you are. Nil fades it out.
    func setting(_ r: Room?) {
        guard r != place else { return }
        place = r; fading?.cancel(); ducking?.cancel(); isChanging = true
        fading = Task {
            while room.volume > 0.02 { room.volume -= 0.06; try? await Task.sleep(for: .milliseconds(30)); if Task.isCancelled { return } }
            room.stop(); room.volume = 0; guard let r, !isSilent else { return }
            let s = await Task.detached(priority: .utility) { r.sound() }.value
            guard !Task.isCancelled, let b = buffer(s), await start(), !Task.isCancelled else { return }
            room.loop(b); room.play()
            isChanging = false
            while room.volume < goal { room.volume = min(goal, room.volume + 0.03); try? await Task.sleep(for: .milliseconds(40)); if Task.isCancelled { return } }
        }
    }
    func knock(_ k: Knock) { guard !isSilent, !isListening, let b = buffer(k.sound()) else { return }; Task { if await start() { knocks.scheduleBuffer(b, completionHandler: nil); knocks.play() } } }

    /// The microphone needs the room to itself.
    func pauseForListening() { stop(); isListening = true; nonisolated(unsafe) let e = engine; Audio.later { e.pause() } }
    func resume() { isListening = false; Task { if place != nil, await start(), place != nil { room.play() } } }

    /// Back from the background or a phone call: the room starts again.
    func wake() { if !isListening, place != nil, !engine.isRunning { resume() } }
    private func restart() { guard !isListening, !engine.isRunning, let p = place else { return }; place = nil; setting(p) }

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
