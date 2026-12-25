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
    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var finish: CheckedContinuation<[Float], Never>?

    struct Result: Sendable { var heard: Ear.Heard, shape: Ear.Shape?, sound: [Float] }
    /// Nil when there is no microphone to use, so the line is built from its sounds instead.
    func hear(_ p: Prompt, _ me: Learner, own: [String: [Data]] = [:]) async -> Result? {
        guard let sound = await record() else { return nil }
        state = .thinking
        let r = await Task.detached(priority: .userInitiated) { () -> Result in
            let g = Ear.shape(of: sound); return Result(heard: Ear.judge(g, wanted: p.line.ne, against: Voices.shared.candidates(for: p, me, own: own), strictly: p.hasOwnWord), shape: g, sound: sound)
        }.value
        state = .idle
        return r
    }
    /// Just the sound, for a learner who says what they want instead of picking it.
    func hearAnything() async -> [Float]? { let s = await record(); if s != nil { state = .idle }; return s }
    private func record() async -> [Float]? {
        guard state != .listening, await AVAudioApplication.requestRecordPermission() else { state = .off; return nil }
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothHFP]); try s.setActive(true)
            let input = engine.inputNode, format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, let ear = EarTap(from: format, tell: { [weak self] l, done in Task { @MainActor in self?.level = min(1, l * 9); if let done { self?.end(done) } } }) else { state = .off; return nil }
            input.installTap(onBus: 0, bufferSize: 2048, format: format, block: ear.block)
            engine.prepare(); try engine.start(); state = .listening
        } catch { engine.inputNode.removeTap(onBus: 0); state = .off; return nil }
        return await withCheckedContinuation { finish = $0 }
    }
    func stop() { end([]) }
    private func end(_ sound: [Float]) {
        guard let f = finish else { return }
        finish = nil; engine.inputNode.removeTap(onBus: 0); engine.stop(); level = 0; f.resume(returning: sound)
    }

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
