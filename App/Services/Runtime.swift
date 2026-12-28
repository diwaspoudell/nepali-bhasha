import Foundation

/// The few calls of ONNX Runtime's C interface that the listening model and the voices need. Not for two threads at once: `Listener` and `Speaker` see to that.
final class Runtime {
    struct Trouble: Error { let text: String }
    private let api: UnsafePointer<OrtApi>
    private var env: OpaquePointer?, how: OpaquePointer?, session: OpaquePointer?, memory: OpaquePointer?

    init(model: String, threads: Int) throws {
        guard let a = OrtGetApiBase()?.pointee.GetApi(UInt32(ORT_API_VERSION)) else { throw Trouble(text: "no ONNX Runtime of this version") }
        api = a
        try check(a.pointee.CreateEnv(ORT_LOGGING_LEVEL_WARNING, "listening", &env))
        try check(a.pointee.CreateSessionOptions(&how)); try check(a.pointee.SetIntraOpNumThreads(how, Int32(threads)))
        try check(a.pointee.CreateSession(env, model, how, &session))
        try check(a.pointee.CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault, &memory))
    }
    deinit { api.pointee.ReleaseMemoryInfo(memory); api.pointee.ReleaseSession(session); api.pointee.ReleaseSessionOptions(how); api.pointee.ReleaseEnv(env) }

    /// One recording in, `bands` rows of `frames` numbers each. Out comes the model's answer, moment after moment.
    func run(_ values: [Float], bands: Int, frames: Int) throws -> [Float] {
        var values = values, long = [Int64(frames)], sound: OpaquePointer?, length: OpaquePointer?, out: OpaquePointer?, info: OpaquePointer?
        defer { for v in [sound, length, out] { api.pointee.ReleaseValue(v) }; api.pointee.ReleaseTensorTypeAndShapeInfo(info) }
        return try values.withUnsafeMutableBytes { v in try long.withUnsafeMutableBytes { l in
            try check(api.pointee.CreateTensorWithDataAsOrtValue(memory, v.baseAddress, v.count, [1, Int64(bands), Int64(frames)], 3, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, &sound))
            try check(api.pointee.CreateTensorWithDataAsOrtValue(memory, l.baseAddress, l.count, [1], 1, ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64, &length))
            try "audio_signal".withCString { a in try "length".withCString { b in try "logprobs".withCString { c in
                try check(api.pointee.Run(session, nil, [a, b], [sound, length], 2, [c], 1, &out))
            } } }
            var count = 0, p: UnsafeMutableRawPointer?
            try check(api.pointee.GetTensorTypeAndShape(out, &info)); try check(api.pointee.GetTensorShapeElementCount(info, &count)); try check(api.pointee.GetTensorMutableData(out, &p))
            return Array(UnsafeBufferPointer(start: p?.assumingMemoryBound(to: Float.self), count: p == nil ? 0 : count))
        } }
    }
    /// Any inputs by name, one output of numbers.
    func run(_ inputs: [(name: String, bytes: UnsafeMutableRawBufferPointer, shape: [Int64], type: ONNXTensorElementDataType)], out name: String) throws -> [Float] {
        var values: [OpaquePointer?] = [], out: OpaquePointer?, info: OpaquePointer?, names: [UnsafePointer<CChar>?] = []
        defer { for v in values + [out] { api.pointee.ReleaseValue(v) }; api.pointee.ReleaseTensorTypeAndShapeInfo(info); for n in names { free(UnsafeMutablePointer(mutating: n)) } }
        for i in inputs {
            var v: OpaquePointer?; try check(api.pointee.CreateTensorWithDataAsOrtValue(memory, i.bytes.baseAddress, i.bytes.count, i.shape, i.shape.count, i.type, &v)); values.append(v); names.append(UnsafePointer(strdup(i.name)))
        }
        try name.withCString { try check(api.pointee.Run(session, nil, names, values, values.count, [$0], 1, &out)) }
        var count = 0, p: UnsafeMutableRawPointer?
        try check(api.pointee.GetTensorTypeAndShape(out, &info)); try check(api.pointee.GetTensorShapeElementCount(info, &count)); try check(api.pointee.GetTensorMutableData(out, &p))
        return Array(UnsafeBufferPointer(start: p?.assumingMemoryBound(to: Float.self), count: p == nil ? 0 : count))
    }
    private func check(_ s: OpaquePointer?) throws {
        guard let s else { return }
        defer { api.pointee.ReleaseStatus(s) }
        throw Trouble(text: api.pointee.GetErrorMessage(s).map { String(cString: $0) } ?? "unknown")
    }
}

/// The two halves of the small Nepali model. The first reads the English line once, the second writes piece after piece. What it has written before stays inside, so nothing is copied out but how likely each next piece is. Not for two threads at once: `Sayer` sees to that.
final class Pair {
    private let api: UnsafePointer<OrtApi>
    private var env: OpaquePointer?, how: OpaquePointer?, listen: OpaquePointer?, write: OpaquePointer?, memory: OpaquePointer?
    private var line: OpaquePointer?, before: OpaquePointer?
    private static let layers: Int64 = 36, heads: Int64 = 8, width: Int64 = 64

    init(listen l: String, say w: String, threads: Int) throws {
        guard let a = OrtGetApiBase()?.pointee.GetApi(UInt32(ORT_API_VERSION)) else { throw Runtime.Trouble(text: "no ONNX Runtime of this version") }
        api = a; try check(a.pointee.CreateEnv(ORT_LOGGING_LEVEL_WARNING, "saying", &env)); try check(a.pointee.CreateSessionOptions(&how)); try check(a.pointee.SetIntraOpNumThreads(how, Int32(threads)))
        try check(a.pointee.CreateSession(env, l, how, &listen)); try check(a.pointee.CreateSession(env, w, how, &write)); try check(a.pointee.CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault, &memory))
    }
    deinit { end(); api.pointee.ReleaseMemoryInfo(memory); api.pointee.ReleaseSession(listen); api.pointee.ReleaseSession(write); api.pointee.ReleaseSessionOptions(how); api.pointee.ReleaseEnv(env) }
    func end() { api.pointee.ReleaseValue(line); api.pointee.ReleaseValue(before); line = nil; before = nil }

    func hear(_ ids: [Int64]) throws {
        end(); var ids = ids
        try ids.withUnsafeMutableBytes { b in
            var v: OpaquePointer?; defer { api.pointee.ReleaseValue(v) }; try check(api.pointee.CreateTensorWithDataAsOrtValue(memory, b.baseAddress, b.count, [1, Int64(b.count / 8)], 2, ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64, &v))
            try "ids".withCString { i in try "line".withCString { o in try check(api.pointee.Run(listen, nil, [i], [v], 1, [o], 1, &line)) } }
        }
    }
    /// The last piece of every line that's being written, and which of the former lines each goes on from. Back comes how likely each next piece is, one line after the other.
    func next(_ last: [Int64], _ from: [Int64]) throws -> [Float] {
        var last = last, from = from, was = before; before = nil; defer { api.pointee.ReleaseValue(was) }
        if was == nil { var a: UnsafeMutablePointer<OrtAllocator>?; try check(api.pointee.GetAllocatorWithDefaultOptions(&a)); try check(api.pointee.CreateTensorAsOrtValue(a, [Self.layers, 1, Self.heads, 0, Self.width], 5, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, &was)) }
        return try last.withUnsafeMutableBytes { l in try from.withUnsafeMutableBytes { f in
            var a: OpaquePointer?, b: OpaquePointer?, info: OpaquePointer?, out: [OpaquePointer?] = [nil, nil]; let shape = [Int64(l.count / 8)]
            defer { for v in [a, b, out[0]] { api.pointee.ReleaseValue(v) }; api.pointee.ReleaseTensorTypeAndShapeInfo(info) }
            try check(api.pointee.CreateTensorWithDataAsOrtValue(memory, l.baseAddress, l.count, shape, 1, ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64, &a)); try check(api.pointee.CreateTensorWithDataAsOrtValue(memory, f.baseAddress, f.count, shape, 1, ONNX_TENSOR_ELEMENT_DATA_TYPE_INT64, &b))
            var names: [UnsafePointer<CChar>?] = []; for n in ["last", "beam", "before", "line", "next", "after"] { names.append(UnsafePointer(strdup(n))) }; defer { for x in names { free(UnsafeMutablePointer(mutating: x)) } }
            try check(api.pointee.Run(write, nil, Array(names[..<4]), [a, b, was, line], 4, Array(names[4...]), 2, &out)); before = out[1]
            var count = 0, p: UnsafeMutableRawPointer?; try check(api.pointee.GetTensorTypeAndShape(out[0], &info)); try check(api.pointee.GetTensorShapeElementCount(info, &count)); try check(api.pointee.GetTensorMutableData(out[0], &p))
            return Array(UnsafeBufferPointer(start: p?.assumingMemoryBound(to: Float.self), count: p == nil ? 0 : count))
        } }
    }
    private func check(_ s: OpaquePointer?) throws { guard let s else { return }; defer { api.pointee.ReleaseStatus(s) }; throw Runtime.Trouble(text: api.pointee.GetErrorMessage(s).map { String(cString: $0) } ?? "unknown") }
}
