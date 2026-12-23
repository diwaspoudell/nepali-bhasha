import CryptoKit
import Foundation

/// Human recordings of the fixed lines. Files in the app bundle (App/Resources/Recordings) ship to everyone;
/// ones made in the booth live on this iPhone and come first.
enum Recordings {
    static let folder = URL.documentsDirectory.appending(path: "recordings", directoryHint: .isDirectory)
    static func key(_ ne: String) -> String { SHA256.hash(data: Data(ne.utf8)).prefix(6).map { String(format: "%02x", $0) }.joined() }
    static func url(_ ne: String) -> URL { try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); return folder.appending(path: key(ne) + ".m4a") }
    static func files() -> [URL] { ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "m4a" } }
    static func all() -> Set<String> { Set(files().map { $0.deletingPathExtension().lastPathComponent }) }
    static func find(_ ne: String) -> URL? {
        let mine = folder.appending(path: key(ne) + ".m4a")
        return FileManager.default.fileExists(atPath: mine.path) ? mine : Bundle.main.url(forResource: key(ne), withExtension: "m4a")
    }
    static var flags: Set<String> { get { Set(UserDefaults.standard.stringArray(forKey: "flags") ?? []) } set { UserDefaults.standard.set(newValue.sorted(), forKey: "flags") } }
    static func flagFile() -> URL? {
        guard !flags.isEmpty else { return nil }
        let u = URL.temporaryDirectory.appending(path: "lines-to-fix.txt"); try? flags.sorted().joined(separator: "\n").write(to: u, atomically: true, encoding: .utf8); return u
    }
}

extension Course {
    /// Every line a learner can hear, once each.
    var allLines: [Line] {
        var out: [Line] = [], seen = Set<String>()
        func add(_ ne: String, _ ro: String, _ en: String) { if seen.insert(ne).inserted { out.append(Line(ne: ne, ro: ro, en: en)) } }
        for w in words { add(w.ne, w.ro, w.en); if let e = w.example { add(e.ne, e.ro, e.en) } }
        for q in check { if let ne = q.ne { add(ne, q.ro ?? "", q.scriptOnly ? "" : q.answers[0].text) } }
        add(order.ne, order.ro, order.say)
        for l in dial.levels { add(l.ne, l.ro, dial.say) }
        for t in talk.turns { add(t.line.ne, t.line.ro, t.line.en); for r in t.replies { if let a = r.answer { add(a.ne, a.ro, a.en) } } }
        add(diary.ne, diary.ro, diary.en)
        add(talk.bye.ne, talk.bye.ro, talk.bye.en)
        for p in phrases { add(p.ne, p.ro, p.en) }
        for t in things { add(t.ne, t.ro, t.en) }
        for n in numbers { add(n.ne, n.ro, n.en) }
        for t in trace { add(t.ne, t.ro, t.hint) }
        return out
    }
}
