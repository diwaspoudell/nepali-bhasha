import Foundation
import NepaliCore

// hear <model> <folder with clips.json and 16 kHz wav files>
struct Clip: Decodable { var file: String, scene: String, said: String, ok: [String] }
let model = URL(filePath: CommandLine.arguments[1]), folder = URL(filePath: CommandLine.arguments[2])
let clips = try JSONDecoder().decode([Clip].self, from: Data(contentsOf: folder.appending(path: "clips.json"))).sorted { $0.scene < $1.scene }
let clock = ContinuousClock(); var t = clock.now
@MainActor func since() -> Double { let d = (clock.now - t) / .seconds(1); t = clock.now; return d }
func memory() -> Double {
    var i = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / 4)
    let ok = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
    return ok == KERN_SUCCESS ? Double(i.phys_footprint) / 1e9 : 0
}
let g = try await Gemma(model: model, cache: FileManager.default.temporaryDirectory.appending(path: "mind"))
print("awake after \(since()) s, \(memory()) GB")
var right = 0, sure = 0, sureAndRight = 0, slowest = 0.0, total = 0.0, scene = ""
for c in clips {
    if c.scene != scene { scene = c.scene; _ = since(); try await g.prepare(scene); print("\(scene) read in \(since()) s") }
    let d = try Data(contentsOf: folder.appending(path: c.file)).dropFirst(44)
    let sound = d.withUnsafeBytes { b in (0..<b.count / 2).map { Float(b.loadUnaligned(fromByteOffset: $0 * 2, as: Int16.self)) / 32768 } }
    _ = since(); let u = try await g.understand(sound, in: scene), s = since(); slowest = max(slowest, s); total += s
    let ok = u.map { c.ok.contains($0.meaning) } ?? false; if ok { right += 1 }
    if let u, u.sure >= Understood.enough { sure += 1; if ok { sureAndRight += 1 } }
    print(ok ? "right" : "wrong", c.said, "|", u?.heard ?? "-", u?.meaning ?? "-", String(format: "%.2f", u?.sure ?? 0), String(format: "%.1f s", s))
}
print("right \(right) of \(clips.count), sure \(sure) and then right \(sureAndRight), \(total / Double(clips.count)) s a line, slowest \(slowest) s, \(memory()) GB")
