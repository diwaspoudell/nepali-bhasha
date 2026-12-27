import Foundation
import NepaliCore

/// Says lines that nobody recorded, with the same two voices as the recordings. On this iPhone, without a network.
actor Speaker {
    static let shared = Speaker()
    private var open: [Voices.Role: Runtime] = [:]
    private static let rate = 22050.0
    /// The voice's own number for each sign. Both voices use the same.
    private static let signs: [Unicode.Scalar: Int64] = ["_": 0, "^": 1, "$": 2, " ": 3, "!": 4, ",": 8, ".": 10, "?": 13, "a": 14, "b": 15, "c": 16, "d": 17, "e": 18, "h": 20, "i": 21, "j": 22, "k": 23, "l": 24, "m": 25, "n": 26, "o": 27, "p": 28, "s": 31, "t": 32, "u": 33, "w": 35, "ŋ": 44, "ɔ": 54, "ɖ": 56, "ə": 59, "ɛ": 61, "ɟ": 64, "ɡ": 66, "ɪ": 74, "ɾ": 92, "ʈ": 98, "ʊ": 100, "ʌ": 102, "ˈ": 120, "ː": 122, "\u{303}": 141, "ʰ": 145]

    /// The sounds of a line as numbers, with the empty sign between them that the voices were trained with.
    static func numbers(_ line: String) -> [Int64] {
        var said = Sounds.say(line); if let l = said.last, !".?!".contains(l) { said += "." }
        return [1] + said.decomposedStringWithCanonicalMapping.unicodeScalars.compactMap { signs[$0] }.flatMap { [0, $0] } + [0, 2]
    }
    /// The line as sound, with how often a second it was measured. Nil when the voice isn't there.
    func say(_ line: String, as role: Voices.Role, slowly: Bool = false) -> (sound: [Float], rate: Double)? {
        let isHer = role != .father, name = isHer ? "mother.onnx" : "father.onnx", higher = isHer ? 1.14 : 1.18
        do {
            let v = try open[isHer ? .mother : .father] ?? Runtime(model: Supplies.file(name).path, threads: 2); open[isHer ? .mother : .father] = v
            // Said longer and played faster: that makes the voice higher at the same pace.
            let x = try v.speak(Self.numbers(line), speaker: isHer ? 15 : nil, length: Float(higher * (slowly ? 1.3 : 1.0))), top = x.map(abs).max() ?? 0
            return top > 0 ? (x.map { $0 / top * 0.8 }, Self.rate * higher) : nil
        } catch { print("the voice didn't speak: \(error)"); return nil }
    }
    func rest() { open = [:] }
}

extension Runtime {
    /// Numbers of sounds in, a voice out.
    func speak(_ ids: [Int64], speaker: Int64?, length: Float) throws -> [Float] {
        var ids = ids, count = [Int64(ids.count)], scales: [Float] = [0.5, length, 0.333], who = [speaker ?? 0]
        return try ids.withUnsafeMutableBytes { a in try count.withUnsafeMutableBytes { b in try scales.withUnsafeMutableBytes { c in try who.withUnsafeMutableBytes { d in
            let inputs: [(String, UnsafeMutableRawBufferPointer, [Int64], ONNXTensorElementDataType)] = [("input", a, [1, Int64(a.count / 8)], ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64), ("input_lengths", b, [1], ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64), ("scales", c, [3], ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT)] + (speaker == nil ? [] : [("sid", d, [1], ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64)])
            return try run(inputs, out: "output")
        } } } }
    }
}
