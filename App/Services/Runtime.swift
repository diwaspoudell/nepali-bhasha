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
