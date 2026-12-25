import Foundation
import NepaliCore
import UIKit

/// AI4Bharat's Nepali listening model, on this iPhone. It needs no network, and the sound never leaves the phone.
/// It takes a few hundred MB while it's open, so it opens when someone is about to speak and closes when the phone needs the room.
actor Listener {
    static let shared = Listener()
    private var open: Runtime?, watch: Task<Void, Never>?

    /// Opening takes a moment, so do it before the learner speaks. False when it can't be used.
    @discardableResult func wake() -> Bool {
        if open != nil { return true }
        guard let file = Bundle.main.url(forResource: "nepali", withExtension: "onnx") else { return false }
        do { open = try Runtime(model: file.path, threads: max(1, min(4, ProcessInfo.processInfo.activeProcessorCount - 2))) } catch { print("the listening model didn't open: \(error)"); return false }
        if watch == nil { watch = Task { for await _ in NotificationCenter.default.notifications(named: UIApplication.didReceiveMemoryWarningNotification).map({ _ in true }) { rest() } } }
        return true
    }
    func rest() { open = nil }

    /// What the model makes of one recording at 16 kHz. Nil when it can't say.
    func trace(of sound: [Float]) -> Catching.Trace? {
        guard wake(), let b = Catching.bands(of: sound) else { return nil }
        do { return Catching.Trace(logs: try open!.run(b.values, bands: b.values.count / b.frames, frames: b.frames)) } catch { print("the listening model gave up: \(error)"); return nil }
    }
}
