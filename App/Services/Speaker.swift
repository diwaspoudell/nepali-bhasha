import Foundation
import NepaliCore

/// Says lines that nobody recorded, with the two voices the owner picked, the same as in the recordings (`tools/voice/again.py`). On this iPhone, without a network.
actor Speaker {
    static let shared = Speaker()
    private var open: [Voices.Role: Runtime] = [:]
    /// Why the last line wasn't said, for the talk run.
    private(set) var trouble = ""
    /// The mother's own number for each sign, and the father's.
    private static let signs: [Unicode.Scalar: Int64] = ["_": 0, "^": 1, "$": 2, " ": 3, "!": 4, ",": 8, ".": 10, "?": 13, "a": 14, "b": 15, "c": 16, "d": 17, "e": 18, "h": 20, "i": 21, "j": 22, "k": 23, "l": 24, "m": 25, "n": 26, "o": 27, "p": 28, "s": 31, "t": 32, "u": 33, "w": 35, "ŋ": 44, "ɔ": 54, "ɖ": 56, "ə": 59, "ɛ": 61, "ɟ": 64, "ɡ": 66, "ɪ": 74, "ɾ": 92, "ʈ": 98, "ʊ": 100, "ʌ": 102, "ˈ": 120, "ː": 122, "\u{303}": 141, "ʰ": 145]

    private static let his: [Unicode.Scalar: Int64] = Dictionary(uniqueKeysWithValues: "_ !\",.:?abcdehijklmnoprstuwzãõĩŋũɔɖəɛɟɡɪɲɳɾʂʃʈʊʋʌʰʲˈˌː\u{303}ẽ".unicodeScalars.enumerated().map { ($1, Int64($0)) })

    /// The sounds of a line as numbers, with the empty sign between them that the voices were trained with.
    static func numbers(_ line: String, his father: Bool = false) -> [Int64] {
        var said = Sounds.say(line); if let l = said.last, !".?!".contains(l) { said += "." }
        if father { return [0] + said.precomposedStringWithCanonicalMapping.unicodeScalars.compactMap { his[$0] }.flatMap { [$0, 0] } }
        return [1] + said.decomposedStringWithCanonicalMapping.unicodeScalars.compactMap { signs[$0] }.flatMap { [0, $0] } + [0, 2]
    }
    /// The line as sound, with how often a second it was measured. Nil when the voice isn't there.
    func say(_ line: String, as role: Voices.Role, slowly: Bool = false) -> (sound: [Float], rate: Double)? {
        let isHis = role == .father, slower: Float = slowly ? 1.3 : 1
        let at = ContinuousClock.now
        do {
            let v = try open[isHis ? .father : .mother] ?? Runtime(model: isHis ? Self.steps().path : Supplies.file("mother.onnx").path, threads: 3); open[isHis ? .father : .mother] = v
            let x = try isHis ? v.speak(Self.numbers(line, his: true), speaker: nil, scales: [0.667, slower, 0.8]) : v.speak(Self.numbers(line), speaker: 15, scales: [0.5, slower, 0.333]), top = x.map(abs).max() ?? 0
            Openings.note("the voice: \(String(format: "%.1f", Double(x.count) / (isHis ? 24000 : 22050))) s of sound in \(Int((ContinuousClock.now - at) / .milliseconds(1))) ms")
            return top > 0 ? (x.map { $0 / top * 0.8 }, isHis ? 24000 : 22050) : nil
        } catch { trouble = "\(error)"; print("the voice didn't speak: \(error)"); return nil }
    }
    /// The father's voice came as it was published. How it's used (`tools/voice/father.py`) is part of the app, and has to lie next to it.
    private static func steps() throws -> URL {
        guard let own = Bundle.main.url(forResource: "father-graph", withExtension: "onnx") else { throw CocoaError(.fileNoSuchFile) }
        let there = Supplies.file("father-graph.onnx"), new = try Data(contentsOf: own)
        if (try? Data(contentsOf: there)) != new { try new.write(to: there, options: .atomic) }
        return there
    }
    func rest() { open = [:] }
}

extension Runtime {
    /// Numbers of sounds in, a voice out.
    func speak(_ ids: [Int64], speaker: Int64?, scales: [Float]) throws -> [Float] {
        var ids = ids, count = [Int64(ids.count)], scales = scales, who = [speaker ?? 0]
        return try ids.withUnsafeMutableBytes { a in try count.withUnsafeMutableBytes { b in try scales.withUnsafeMutableBytes { c in try who.withUnsafeMutableBytes { d in
            let inputs: [(String, UnsafeMutableRawBufferPointer, [Int64], ONNXTensorElementDataType)] = [("input", a, [1, Int64(a.count / 8)], ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64), ("input_lengths", b, [1], ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64), ("scales", c, [3], ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT)] + (speaker == nil ? [] : [("sid", d, [1], ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64)])
            return try run(inputs, out: "output")
        } } } }
    }
}
