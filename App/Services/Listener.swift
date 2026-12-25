import Foundation
import NepaliCore
@preconcurrency import OnnxRuntimeBindings
import UIKit

/// AI4Bharat's Nepali listening model, on this iPhone. It needs no network, and the sound never leaves the phone.
/// It takes a few hundred MB while it's open, so it opens when someone is about to speak and closes when the phone needs the room.
actor Listener {
    static let shared = Listener()
    private var open: (env: ORTEnv, session: ORTSession)?
    private var watch: Task<Void, Never>?

    /// Opening takes a moment, so do it before the learner speaks. False when it can't be used, and then stored voices are compared instead.
    @discardableResult func wake() -> Bool {
        if open != nil { return true }
        guard let file = Bundle.main.url(forResource: "nepali", withExtension: "onnx") else { return false }
        do {
            let env = try ORTEnv(loggingLevel: .warning), how = try ORTSessionOptions()
            try how.setGraphOptimizationLevel(.all); try how.setIntraOpNumThreads(Int32(max(1, min(4, ProcessInfo.processInfo.activeProcessorCount - 2))))
            open = (env, try ORTSession(env: env, modelPath: file.path, sessionOptions: how))
        } catch { print("the listening model didn't open: \(error)"); return false }
        watch = watch ?? Task { [weak self] in for await _ in NotificationCenter.default.notifications(named: UIApplication.didReceiveMemoryWarningNotification).map({ _ in true }) { await self?.rest() } }
        return true
    }
    func rest() { open = nil }

    /// What the model makes of one recording at 16 kHz. Nil when it can't say.
    func trace(of sound: [Float]) -> Catching.Trace? {
        guard wake(), let session = open?.session, let b = Catching.bands(of: sound) else { return nil }
        do {
            let bands = b.values.withUnsafeBytes { NSMutableData(bytes: $0.baseAddress!, length: $0.count) }
            var frames = Int64(b.frames); let count = NSMutableData(bytes: &frames, length: 8)
            let said = try session.run(withInputs: ["audio_signal": ORTValue(tensorData: bands, elementType: .float, shape: [1, 80, NSNumber(value: b.frames)]), "length": ORTValue(tensorData: count, elementType: .int64, shape: [1])], outputNames: ["logprobs"], runOptions: nil)
            guard let d = try said["logprobs"]?.tensorData() as Data? else { return nil }
            return Catching.Trace(logs: d.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) })
        } catch { print("the listening model gave up: \(error)"); return nil }
    }
}
