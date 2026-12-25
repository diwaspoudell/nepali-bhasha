import AVFoundation

/// Changes to the app's sound: which way it goes, and engines starting and stopping. iOS can take seconds over these when the
/// camera or a phone call has just had the sound, so they wait their turn on a queue of their own and never on the main thread.
enum Audio {
    private static let queue = DispatchQueue(label: "sound", qos: .userInitiated)
    static func run<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T { await withCheckedContinuation { c in queue.async { c.resume(returning: work()) } } }
    static func later(_ work: @escaping @Sendable () -> Void) { queue.async(execute: work) }

    /// Only from inside run or later.
    @discardableResult static func use(_ c: AVAudioSession.Category, mode: AVAudioSession.Mode = .default, options: AVAudioSession.CategoryOptions) -> Bool {
        let s = AVAudioSession.sharedInstance()
        do { try s.setCategory(c, mode: mode, options: options); try s.setActive(true); return true } catch { return false }
    }
}
