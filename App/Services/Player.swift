import AVFoundation
import NepaliCore

/// Says a line in one of the app's own voices, one at a time.
@MainActor
final class Player: NSObject, AVAudioPlayerDelegate {
    static let shared = Player()
    private var player: AVAudioPlayer?, waiting: CheckedContinuation<Void, Never>?

    /// Returns when the line has been said, or straight away if there is no recording of it.
    @discardableResult
    func say(_ line: String, as role: Voices.Role = .you, slowly: Bool = false) async -> Bool {
        stop()
        guard let url = Voices.shared.clip(line, role), let p = try? AVAudioPlayer(contentsOf: url) else { return false }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        try? AVAudioSession.sharedInstance().setActive(true)
        p.enableRate = true; p.rate = slowly ? 0.74 : 1; p.delegate = self
        player = p
        guard p.play() else { player = nil; return false }
        await withCheckedContinuation { waiting = $0 }
        return true
    }
    func stop() { player?.stop(); player = nil; waiting?.resume(); waiting = nil }

    nonisolated func audioPlayerDidFinishPlaying(_ p: AVAudioPlayer, successfully: Bool) {
        let id = ObjectIdentifier(p)
        Task { @MainActor in if let mine = self.player, ObjectIdentifier(mine) == id { self.stop() } }
    }
}
