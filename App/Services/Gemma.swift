#if canImport(LiteRTLM)
import Foundation
import LiteRTLM
import NepaliCore

/// The small model itself, Gemma 4 E4B, run by Google's LiteRT-LM on this iPhone. It hears a line, writes it down for itself and
/// picks a meaning from a fixed list. What it writes down is never shown as Nepali to learn from.
actor Gemma {
    private let engine: Engine
    private var scenes: [String: Session] = [:]

    /// The processor and not the graphics chip: about 1 GB of memory instead of 3.4, and the long part of the question is read only once.
    init(model: URL, cache: URL) async throws {
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        engine = Engine(engineConfig: try EngineConfig(modelPath: model.path, backend: .cpu(), audioBackend: .cpu(), maxNumTokens: 2048, cacheDir: cache.path))
        try await engine.initialize()
    }

    /// Reads everything about a scene that stays the same, so each line after that takes only a moment.
    func prepare(_ scene: String) async throws {
        guard scenes[scene] == nil, let m = Meanings.all[scene] else { return }
        let s = try await engine.createSession(with: SessionConfig(applyPromptTemplate: false))
        try await s.runPrefill([.text("<|turn>user\n" + m.question)])
        scenes = [scene: s] // one scene at a time is enough, and each takes memory
    }

    func understand(_ sound: [Float], in scene: String) async throws -> Understood? {
        try await prepare(scene)
        guard let s = scenes[scene], let m = Meanings.all[scene] else { return nil }
        let heard = try await write(down: sound)
        guard !heard.isEmpty else { return nil }
        return try await meaning(of: heard, m, s)
    }
    func write(down sound: [Float]) async throws -> String {
        let c = try await engine.createConversation(); defer { c.close() }
        let said = try await c.sendMessage(Message(contents: [.text(Meanings.transcribe), .audioData(Self.wav(sound))]), maxOutputTokens: 60)
        return said.toString.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private func meaning(of heard: String, _ m: Meanings, _ s: Session) async throws -> Understood? {
        let one = try s.clone(); defer { one.close() }
        try await one.runPrefill([.text(heard + "<turn|>\n<|turn>model\n")])
        return m.understood(heard, try await one.runTextScoring(m.letters).map { Double($0.score) })
    }

    /// 16 kHz sound as a WAV file, which is what the model takes.
    static func wav(_ x: [Float]) -> Data {
        var d = Data()
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let rate = UInt32(Ear.rate), bytes = UInt32(x.count * 2)
        d.append(contentsOf: "RIFF".utf8); put(36 + bytes); d.append(contentsOf: "WAVEfmt ".utf8); put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(rate); put(rate * 2); put(UInt16(2)); put(UInt16(16))
        d.append(contentsOf: "data".utf8); put(bytes)
        for v in x { put(Int16(max(-1, min(1, v)) * 32767)) }
        return d
    }
}
#endif
