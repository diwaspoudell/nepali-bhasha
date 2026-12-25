import Foundation
import NepaliCore
import Observation
import WidgetKit

/// Keeps what the learner knows in one file on this iPhone. An update of the app never resets it.
@MainActor @Observable
final class Store {
    private struct Saved: Codable { var learner: Learner, voice: [String: [Data]], heard: [String: Int]?, found: Set<String>?, family: Family? }
    private(set) var learner = Learner()
    /// The learner's own last two good recordings of each line, as shapes and not as sound.
    private(set) var voice: [String: [Data]] = [:]
    /// How often each thing people say has been heard with its meaning. After a few times the meaning waits behind a tap.
    @ObservationIgnored private var hearings: [String: Int] = [:]
    /// Things in the room named with the camera.
    private(set) var found: Set<String> = []
    /// The family course: what they want Nepali for, what they call people, and which calls are theirs.
    private(set) var family = Family()
    @ObservationIgnored private let file: URL

    init(file: URL = URL.applicationSupportDirectory.appending(path: "learner.json")) {
        self.file = file
        guard let d = try? Data(contentsOf: file) else { return }
        if let s = try? JSONDecoder().decode(Saved.self, from: d) { learner = s.learner; voice = s.voice; hearings = s.heard ?? [:]; found = s.found ?? []; family = s.family ?? Family() }
        else { try? FileManager.default.moveItem(at: file, to: file.appendingPathExtension("unreadable")) } // never write over something that might be saved later
    }
    func change(_ work: (inout Learner) -> Void) { work(&learner); save() }
    func keep(_ l: Learner) { learner = l; save() }
    func family(_ work: (inout Family) -> Void) { work(&family); save() }
    func find(_ thing: String) { found.insert(thing); save() }

    private func save() {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        do { try JSONEncoder().encode(Saved(learner: learner, voice: voice, heard: hearings, found: found, family: family)).write(to: file, options: .atomic) } catch { print("not saved: \(error)") }
    }
    /// What the widget may ask for: lines from the scenes that they have said. Until there is one, those of the first version of the app.
    static func glance(_ l: Learner, _ f: Family = Family(), _ c: Content = .shared) -> Glance {
        let s = Situations.shared, mine = s.lines.filter { f.standing.at($0.key) > 1 }.map { Glance.Ask(cue: $0.value.en, ne: $0.value.ne, ro: $0.value.ro, due: 0) }.sorted { $0.ne < $1.ne }
        if !mine.isEmpty { return Glance(asks: mine) }
        return Glance(asks: c.items.filter { !$0.isListening && l.strength($0.id) > 0 }.map { let i = l.said($0); return Glance.Ask(cue: i.ask, ne: i.ne, ro: i.ro, due: l.memory[$0.id]?.due ?? 0) }.sorted { ($0.due, $0.ne) < ($1.due, $1.ne) })
    }
    /// Tells the widget, once a scene is over.
    func updateWidget() { let g = Self.glance(learner, family); if g != Glance.read() { g.write(); WidgetCenter.shared.reloadAllTimelines() } }
}
