import AVFoundation
import Observation
import Speech

/// Records you. For Nepali it only measures the sound, because iOS has no Nepali speech recognition.
/// For English it also turns the words into text, on the iPhone.
@MainActor @Observable
final class Listener {
    enum State: Equatable { case idle, listening, denied(String) }
    private(set) var state = State.idle
    private(set) var text = ""
    private(set) var level: Float = 0
    private let engine = AVAudioEngine()
    private var levels: [Float] = []
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func start(english: Bool) async {
        guard state != .listening else { return }
        text = ""; levels = []
        guard await AVAudioApplication.requestRecordPermission() else { state = .denied("Turn on the microphone for Nepali Bhasha in Settings."); return }
        if english {
            let ok = await withCheckedContinuation { c in SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) } }
            guard ok, let r = SFSpeechRecognizer(locale: Locale(identifier: "en-US")), r.isAvailable, r.supportsOnDeviceRecognition else { state = .denied("English speech isn't ready on this iPhone. You can type it instead."); return }
            let q = SFSpeechAudioBufferRecognitionRequest()
            q.requiresOnDeviceRecognition = true; q.shouldReportPartialResults = true
            request = q
            task = r.recognitionTask(with: q) { [weak self] res, _ in
                guard let t = res?.bestTranscription.formattedString else { return }
                Task { @MainActor in self?.text = t }
            }
        }
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
            try s.setActive(true)
            let input = engine.inputNode, f = input.outputFormat(forBus: 0)
            guard f.sampleRate > 0 else { throw CocoaError(.featureUnsupported) }
            input.installTap(onBus: 0, bufferSize: 2048, format: f) { [weak self, request] b, _ in
                request?.append(b)
                let l = SoundShape.levels(b)
                Task { @MainActor in self?.levels += l; self?.level = l.max() ?? 0 }
            }
            engine.prepare(); try engine.start()
            state = .listening
        } catch { state = .denied("The microphone isn't available right now."); tidy() }
    }

    /// Ends the recording and gives its shape.
    func stop() async -> SoundShape {
        guard state == .listening else { return SoundShape(levels: [], step: SoundShape.step) }
        state = .idle
        request?.endAudio(); tidy()
        try? await Task.sleep(for: .milliseconds(request == nil ? 80 : 500))
        task?.finish(); task = nil; request = nil
        return SoundShape(levels: levels, step: SoundShape.step)
    }
    private func tidy() { engine.inputNode.removeTap(onBus: 0); engine.stop(); level = 0 }
}
