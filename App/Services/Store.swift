import Foundation
import NepaliCore
import Observation

/// Keeps what the learner knows in one file on this iPhone. An update of the app never resets it.
@MainActor @Observable
final class Store {
    private struct Saved: Codable { var learner: Learner, voice: [String: [Data]] }
    private(set) var learner = Learner()
    /// The learner's own last two good recordings of each line, as shapes and not as sound.
    private(set) var voice: [String: [Data]] = [:]
    @ObservationIgnored private let file: URL

    init(file: URL = URL.applicationSupportDirectory.appending(path: "learner.json")) {
        self.file = file
        guard let d = try? Data(contentsOf: file) else { return }
        if let s = try? JSONDecoder().decode(Saved.self, from: d) { learner = s.learner; voice = s.voice }
        else { try? FileManager.default.moveItem(at: file, to: file.appendingPathExtension("unreadable")) } // never write over something that might be saved later
    }
    func change(_ work: (inout Learner) -> Void) { work(&learner); save() }
    func remember(_ shape: Ear.Shape, saying line: String) { voice[line] = Array(((voice[line] ?? []) + [Ear.pack(shape)]).suffix(2)); save() }

    private func save() {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        do { try JSONEncoder().encode(Saved(learner: learner, voice: voice)).write(to: file, options: .atomic) } catch { print("not saved: \(error)") }
    }
}
