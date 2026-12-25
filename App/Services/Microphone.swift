import AVFoundation
import NepaliCore
import Observation

/// Listens to one line and works out which it was. The sound never leaves the iPhone and isn't kept.
@MainActor @Observable
final class Microphone {
    enum State: Equatable { case idle, listening, thinking, off }
    private(set) var state = State.idle
    /// 0 to 1, for the line that trembles with your voice.
    private(set) var level = 0.0
    /// Opens the microphone and tells how loud it is, then the whole sound once the speaker has finished. Gives back how to close it, or nil.
    typealias Opener = @Sendable (@escaping @Sendable (Double, [Float]?) -> Void) async -> (@Sendable () -> Void)?
    private let opener: Opener
    private let silence: Duration
    private let longest: Duration
    @ObservationIgnored private var close: (@Sendable () -> Void)?
    @ObservationIgnored private var finish: CheckedContinuation<[Float]?, Never>?
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var isStopped = false
    @ObservationIgnored private var hasSound = false

    init(silence: Duration = .seconds(3), longest: Duration = .seconds(12), open: @escaping Opener = Microphone.iPhone) { self.silence = silence; self.longest = longest; opener = open }

    /// Nil when there is no microphone to use, so the line is built from its sounds instead.
    func hear(_ p: Prompt, _ me: Learner, own: [String: [Data]] = [:]) async -> (heard: Ear.Heard, shape: Ear.Shape?)? {
        guard state == .idle || state == .off else { return nil }
        guard await AVAudioApplication.requestRecordPermission() else { state = .off; return nil }
        Task { await Listener.shared.wake() }
        guard let sound = await listen() else { state = .idle; return nil }
        state = .thinking
        let r = await Task.detached(priority: .userInitiated) { () -> (Ear.Heard, Ear.Shape?) in
            guard let g = Ear.shape(of: sound) else { return (.nothing, nil) }
            let lines = Voices.shared.candidates(for: p, me, own: own)
            if let t = await Listener.shared.trace(of: sound) { return (Catching.judge(t, wanted: p.line.ne, among: lines.keys), g) }
            return (Ear.judge(g, wanted: p.line.ne, against: lines, strictly: p.hasOwnWord), g)
        }.value
        state = .idle
        return (heard: r.0, shape: r.1)
    }
    /// The same for a line of the family course. Any line will do, because the listening model needs only its text. Nil when it can't be used.
    func hear(_ line: String, among others: [String]) async -> Ear.Heard? {
        guard state == .idle || state == .off else { return nil }
        guard await AVAudioApplication.requestRecordPermission() else { state = .off; return nil }
        guard await Listener.shared.wake() else { return nil }
        guard let sound = await listen() else { state = .idle; return nil }
        state = .thinking; defer { state = .idle }
        return await Task.detached(priority: .userInitiated) { () -> Ear.Heard? in
            guard Ear.shape(of: sound) != nil else { return .nothing }
            return await Listener.shared.trace(of: sound).map { Catching.judge($0, wanted: line, among: others) }
        }.value
    }
    /// One line's worth of sound. It always comes back: empty when stopped, nil when the microphone gives nothing at all,
    /// which happens when the camera or a call has just had it.
    func listen() async -> [Float]? {
        state = .listening; turn += 1; isStopped = false; hasSound = false; let me = turn
        close = await opener { [weak self] l, done in Task { @MainActor in guard let self, self.turn == me else { return }; self.hasSound = true; self.level = min(1, l * 9); if let done { self.end(done) } } }
        guard close != nil else { return nil }
        if isStopped { end([]); return [] }
        let watch = Task {
            try? await Task.sleep(for: silence); if !Task.isCancelled, turn == me, !hasSound { return end(nil) }
            try? await Task.sleep(for: longest - silence); if !Task.isCancelled, turn == me { end([]) }
        }
        defer { watch.cancel() }
        return await withCheckedContinuation { finish = $0 }
    }
    func stop() { isStopped = true; if finish != nil { end([]) } }
    private func end(_ sound: [Float]?) {
        close?(); close = nil; level = 0
        guard let f = finish else { return }
        finish = nil; f.resume(returning: sound)
    }

    /// A new engine each time: one made before the camera had the sound can still believe in the old microphone.
    nonisolated static let iPhone: Opener = { tell in
        let o = await Audio.run { () -> Opened? in
            guard Audio.use(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothHFP]) else { return nil }
            let engine = AVAudioEngine(), input = engine.inputNode, format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0, let ear = EarTap(from: format, tell: tell) else { return nil }
            input.installTap(onBus: 0, bufferSize: 2048, format: format, block: ear.block); engine.prepare()
            do { try engine.start() } catch { input.removeTap(onBus: 0); return nil }
            return Opened(engine: engine)
        }
        guard let o else { return nil }
        return { Audio.later { o.engine.inputNode.removeTap(onBus: 0); o.engine.stop() } }
    }
    private struct Opened: @unchecked Sendable { let engine: AVAudioEngine }

    /// Any recording as the 16 kHz sound the matcher wants.
    nonisolated static func sound(of file: URL) throws -> [Float] {
        let f = try AVAudioFile(forReading: file)
        guard let b = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length)), let c = Resampler(from: f.processingFormat) else { return [] }
        try f.read(into: b)
        return c.convert(b)
    }
}

final class Resampler {
    private let converter: AVAudioConverter, out: AVAudioFormat
    init?(from: AVAudioFormat) {
        guard let o = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: Ear.rate, channels: 1, interleaved: false), let c = AVAudioConverter(from: from, to: o) else { return nil }
        converter = c; out = o
    }
    func convert(_ b: AVAudioPCMBuffer) -> [Float] {
        guard let o = AVAudioPCMBuffer(pcmFormat: out, frameCapacity: AVAudioFrameCount(Double(b.frameLength) * out.sampleRate / b.format.sampleRate) + 64) else { return [] }
        nonisolated(unsafe) var given = false; nonisolated(unsafe) let source = b
        converter.convert(to: o, error: nil) { _, status in
            if given { status.pointee = .noDataNow; return nil }
            given = true; status.pointee = .haveData; return source
        }
        return o.floatChannelData.map { Array(UnsafeBufferPointer(start: $0[0], count: Int(o.frameLength))) } ?? []
    }
}

/// Runs on the audio thread: collects the sound and notices when the speaker has finished.
private final class EarTap: @unchecked Sendable {
    private let resampler: Resampler, tell: @Sendable (Double, [Float]?) -> Void
    private var sound: [Float] = [], end = Endpoint(), done = false
    init?(from f: AVAudioFormat, tell: @escaping @Sendable (Double, [Float]?) -> Void) { guard let r = Resampler(from: f) else { return nil }; resampler = r; self.tell = tell }
    var block: AVAudioNodeTapBlock {
        { [self] b, _ in
            guard !done else { return }
            let x = resampler.convert(b); guard !x.isEmpty else { return }
            sound += x
            let l = Double(x.reduce(0) { $0 + $1 * $1 } / Float(x.count)).squareRoot()
            done = end.add(l, seconds: Double(x.count) / Ear.rate)
            tell(l, done ? sound : nil)
        }
    }
}
