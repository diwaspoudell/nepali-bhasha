import AVFoundation
import NepaliCore
import Observation

/// Listens to one answer and works out what was meant. The sound never leaves the iPhone and isn't kept.
@MainActor @Observable
final class Microphone {
    enum State: Equatable { case idle, listening, thinking, off }
    private(set) var state = State.idle
    /// 0 to 1, for the line that trembles with your voice.
    private(set) var level = 0.0
    /// What was heard so far, in a short pause that may be the end, or everything, once the speaker has finished.
    enum Heard: Sendable { case soFar([Float]), all([Float]) }
    /// Opens the microphone and tells how loud it is, and what it heard when somebody stops. Gives back how to close it, or nil.
    typealias Opener = @Sendable (@escaping @Sendable (Double, Heard?) -> Void) async -> (@Sendable () -> Void)?
    private let opener: Opener
    /// May the app listen, and what was said? A test answers both itself.
    private let may: @Sendable () async -> Bool, writes: @Sendable ([Float]) async -> String?
    private let silence: Duration
    private let longest: Duration
    @ObservationIgnored private var close: (@Sendable () -> Void)?
    @ObservationIgnored private var finish: CheckedContinuation<[Float]?, Never>?
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var isStopped = false
    @ObservationIgnored private var hasSound = false
    @ObservationIgnored private var loudest = 0.0
    @ObservationIgnored private var early: (([Float]) -> Void)?
    @ObservationIgnored private var lastVoice = Date.now
    /// How long ago the learner's voice stopped, when the last words were there.
    @ObservationIgnored private(set) var pause: Double?

    init(silence: Duration = .seconds(3), longest: Duration = .seconds(23), open: @escaping Opener = Microphone.iPhone, may: @escaping @Sendable () async -> Bool = { await AVAudioApplication.requestRecordPermission() }, writes: @escaping @Sendable ([Float]) async -> String? = { await Listener.shared.trace(of: $0)?.said }) { self.silence = silence; self.longest = longest; self.may = may; self.writes = writes; opener = open }

    /// What did they mean, in whatever words? Nil when there is no microphone to use, or no listening model, so the line is put together instead.
    func hear(_ m: Moment) async -> Caught? {
        guard state == .idle || state == .off else { return nil }
        guard await AVAudioApplication.requestRecordPermission() else { state = .off; return nil }
        guard await Listener.shared.wake() else { return nil }
        let began = Date.now
        guard let sound = await listen() else { state = .idle; return nil }
        let seconds = Date.now.timeIntervalSince(began), wasStopped = isStopped
        state = .thinking; defer { state = .idle }
        let r = await Task.detached(priority: .userInitiated) { () -> Caught? in
            guard !sound.isEmpty else { return .nothing }
            return await Listener.shared.trace(of: sound).map { m.caught($0) }
        }.value
        if !wasStopped, let r { Lately.shared.add(r, to: m, seconds: seconds, loudest: loudest) }
        return r
    }
    /// Whatever they said, written down. Empty when nobody spoke, nil when there's no microphone to use.
    /// `early` gets the words already in a short pause, so that an answer can be thought about while it's still open whether they go on.
    func words(early tell: ((String) -> Void)? = nil) async -> String? {
        guard state == .idle || state == .off else { return nil }
        guard await may() else { state = .off; return nil }; let writes = writes
        if let tell { early = { x in Task { if let w = await Task.detached(priority: .userInitiated, operation: { await writes(x) }).value, !w.isEmpty { tell(w) } } } }
        defer { early = nil; pause = Date.now.timeIntervalSince(lastVoice) }
        guard await Listener.shared.wake(), let sound = await listen() else { state = .idle; return nil }
        state = .thinking; defer { state = .idle }; if sound.isEmpty { return "" }
        return await Task.detached(priority: .userInitiated) { await writes(sound) ?? "" }.value
    }
    /// One line's worth of sound. It always comes back: empty when stopped, nil when the microphone gives nothing at all,
    /// which happens when the camera or a call has just had it.
    func listen() async -> [Float]? {
        state = .listening; turn += 1; isStopped = false; hasSound = false; loudest = 0; let me = turn
        close = await opener { [weak self] l, heard in
            Task { @MainActor in
                guard let self, self.turn == me else { return }
                self.hasSound = true; self.level = min(1, l * 9); self.loudest = max(self.loudest, l); if l > self.loudest * 0.25 { self.lastVoice = .now }
                switch heard { case .all(let x): self.end(x); case .soFar(let x): self.early?(x); case nil: break }
            }
        }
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

/// What the listening wrote down for the last answers, so that whoever tries the app can see where it went wrong. It's gone when the app closes, and no sound is in it.
@MainActor @Observable final class Lately {
    struct Answer: Identifiable { let id = UUID(); var to: String, said: String, note: String, seconds: Double, loudest: Double }
    static let shared = Lately()
    private(set) var all: [Answer] = []
    func add(_ c: Caught, to m: Moment, seconds: Double, loudest: Double) {
        let (said, note): (String, String) = switch c { case .meant(_, let s): (s, "Understood"); case .unplaced(let s): (s, m.turn == "free" ? "Heard" : "Heard, and couldn't place it"); default: ("", "Heard nobody") }
        all.insert(Answer(to: m.page.theirs?.en ?? m.page.cue, said: said, note: note, seconds: seconds, loudest: loudest), at: 0); all = Array(all.prefix(40))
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
    private let resampler: Resampler, tell: @Sendable (Double, Microphone.Heard?) -> Void
    private var sound: [Float] = [], end = Endpoint(), done = false, isPaused = false
    init?(from f: AVAudioFormat, tell: @escaping @Sendable (Double, Microphone.Heard?) -> Void) { guard let r = Resampler(from: f) else { return nil }; resampler = r; self.tell = tell }
    var block: AVAudioNodeTapBlock {
        { [self] b, _ in
            guard !done else { return }
            let x = resampler.convert(b); guard !x.isEmpty else { return }
            sound += x
            let l = Double(x.reduce(0) { $0 + $1 * $1 } / Float(x.count)).squareRoot()
            done = end.add(l, seconds: Double(x.count) / Ear.rate)
            let may = end.mayBeOver, isNew = may && !isPaused; isPaused = may
            tell(l, done ? .all(sound) : isNew ? .soFar(sound) : nil) // also when it seemed that nobody spoke: a very quiet or very even voice can seem so, and the model writes nothing down for a room without one
        }
    }
}
