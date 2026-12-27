import Foundation
import FoundationModels

// Asks the model that Apple built into this Mac the forty questions of cases.json, the way Nepali Teacher would on an iPhone, and keeps what it said and how long it took.
// apple check      what this Mac is and whether the model is there (ends with 3 when it isn't)
// apple first      one question in a process of its own: how long the first word takes after a fresh start
// apple all <cases.json> <results.json>      "pretend" as a fourth word tries the way through without any model

struct Cases: Decodable {
    struct Teacher: Decodable { let after: [Int], instructions: String }
    struct Step: Decodable { let id: Int, `do`: String, who: String?, instructions: String, shots: [[String]]?, lines: [String]?, line: String?, of: Int?, teacher: Teacher? }
    let questions: Int, steps: [Step]
}
struct Answer: Codable { var step: Int, kind: String, who: String?, asked: String, said: String, hint: String?, firstWordMs: Int?, wholeMs: Int, wentWrong: String?, secondTry: String? }
struct Results: Codable { var macOS: String, chip: String, memoryGB: Int, model: String, context: Int, language: String, pretend: Bool, firstWordInFreshProcessMs: [Int], answers: [Answer] }

func sys(_ name: String) -> String { var n = 0; sysctlbyname(name, nil, &n, nil, 0); guard n > 0 else { return "?" }; var b = [UInt8](repeating: 0, count: n); sysctlbyname(name, &b, &n, nil, 0); return String(decoding: b.prefix { $0 != 0 }, as: UTF8.self) }
func ms(_ from: Date) -> Int { Int(Date.now.timeIntervalSince(from) * 1000) }
/// What an error says, without anything that tells whose Mac it is.
func plain(_ e: any Error) -> String { String("\(e)".replacingOccurrences(of: NSHomeDirectory(), with: "~").prefix(300)) }

let pretend = CommandLine.arguments.contains("pretend")
let chip = sys("machdep.cpu.brand_string"), memory = Int((Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824).rounded())
let system = ProcessInfo.processInfo.operatingSystemVersion
let version = "\(system.majorVersion).\(system.minorVersion).\(system.patchVersion)"

func model() -> (name: String, context: Int) {
    let m = SystemLanguageModel.default
    #if compiler(>=6.4)
    if #available(macOS 27, *) { return ("\(m.variant.displayName)", m.contextSize) }
    #endif
    return ("not told (an older Xcode can't ask)", 0)
}

/// One talk with the model. What was said before stays in it, as it would on the iPhone.
final class Talk {
    private var session: LanguageModelSession?
    private let instructions: String, shots: [[String]]
    init(_ instructions: String, _ shots: [[String]] = []) { self.instructions = instructions; self.shots = shots; session = pretend ? nil : make(.default) }

    private func make(_ m: SystemLanguageModel) -> LanguageModelSession {
        let text = { (s: String) in [Transcript.Segment.text(Transcript.TextSegment(content: s))] }
        var t: [Transcript.Entry] = [.instructions(Transcript.Instructions(segments: text(instructions), toolDefinitions: []))]
        for s in shots { t.append(.prompt(Transcript.Prompt(segments: text(s[0])))); t.append(.response(Transcript.Response(assetIDs: [], segments: text(s[1])))) }
        return LanguageModelSession(model: m, tools: [], transcript: Transcript(entries: t))
    }
    private func once(_ s: LanguageModelSession, _ line: String, _ most: Int, _ warmth: Double) async throws -> (String, Int, Int) {
        let a = Date.now; var first: Int?, all = ""
        for try await part in s.streamResponse(to: line, options: GenerationOptions(sampling: .random(probabilityThreshold: 0.9, seed: 3), temperature: warmth, maximumResponseTokens: most)) {
            if !part.content.isEmpty { if first == nil { first = ms(a) }; all = part.content }
        }
        return (all.trimmingCharacters(in: .whitespacesAndNewlines), first ?? ms(a), ms(a))
    }
    func ask(_ line: String, most: Int = 60, warmth: Double = 0.5) async -> Answer {
        var a = Answer(step: 0, kind: "", who: nil, asked: line, said: "", hint: nil, firstWordMs: nil, wholeMs: 0, wentWrong: nil, secondTry: nil)
        guard let session else { a.said = "I heard: \(line.prefix(40))"; a.firstWordMs = 1; a.wholeMs = 2; return a }
        let began = Date.now
        do { (a.said, a.firstWordMs, a.wholeMs) = try await once(session, line, most, warmth) } catch {
            a.wentWrong = plain(error); a.wholeMs = ms(began)
            // Would it have answered with Apple's softer guard, the one for working with given text?
            if let r = try? await once(make(SystemLanguageModel(guardrails: .permissiveContentTransformations)), line, most, warmth) { a.secondTry = r.0 }
        }
        return a
    }
}

func check() -> Bool {
    print("This Mac: macOS \(version), \(chip), \(memory) GB of memory")
    guard system.majorVersion >= 27 || pretend else { print("STOPPED: this test needs macOS 27 or later. The model in macOS \(system.majorVersion) is an older one. Nothing was changed."); return false }
    let m = SystemLanguageModel.default
    switch m.availability {
    case .available: let k = model(); print("Apple's model: \(k.name), room for \(k.context) tokens"); return true
    case .unavailable(.deviceNotEligible): print("STOPPED: this Mac can't run Apple's model (not eligible). Nothing was changed.")
    case .unavailable(.appleIntelligenceNotEnabled): print("STOPPED: Apple Intelligence is off on this Mac. Its owner can turn it on in System Settings, then run this again. Nothing was changed.")
    case .unavailable(.modelNotReady): print("STOPPED: Apple's model isn't ready, it's probably still being fetched by macOS. Try again later. Nothing was changed.")
    case .unavailable(let other): print("STOPPED: Apple's model isn't there (\(other)). Nothing was changed.")
    }
    return pretend
}

func notes(_ s: String, _ letter: String) -> [String] { s.split(separator: "\n").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " -*•\"")) }.filter { $0.hasPrefix(letter + ":") }.map { $0.dropFirst(letter.count + 1).trimmingCharacters(in: .whitespaces) } }

func all(_ cases: Cases, to file: URL) async throws {
    let k = pretend ? ("pretend", 0) : model()
    var r = Results(macOS: version, chip: chip, memoryGB: memory, model: k.0, context: k.1, language: Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "?", pretend: pretend, firstWordInFreshProcessMs: [], answers: [])
    var talks: [Int: [Answer]] = [:], kept: [Int: String] = [:], passed: [String] = []
    func save() throws { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]; try e.encode(r).write(to: file) }
    func add(_ x: Answer, _ step: Cases.Step, _ kind: String) throws -> Answer {
        var a = x; a.step = step.id; a.kind = kind; a.who = step.who; r.answers.append(a); try save()
        print("\(r.answers.count)/\(cases.questions)  \(a.asked.split(separator: "\n").last ?? "")\n      \(a.wentWrong.map { "WENT WRONG: " + $0 } ?? a.said.replacingOccurrences(of: "\n", with: "\n      "))   [\(a.firstWordMs.map(String.init) ?? "-") ms, \(a.wholeMs) ms]"); return a
    }
    for s in cases.steps {
        switch s.do {
        case "talk":
            let mine = kept[1].map { n in (notes(n, "They").map { "They told you (2 days ago): " + $0 } + notes(n, "I").map { "You told them (2 days ago): " + $0 }).joined(separator: "\n- ") } ?? ""
            let t = Talk(s.instructions.replacingOccurrences(of: "{notes of 1}", with: mine.isEmpty ? "nothing" : mine).replacingOccurrences(of: "{passed on}", with: passed.isEmpty ? "nothing" : passed.map { "Aama told you (2 days ago) about the person you talk to now: " + $0 }.joined(separator: "\n- ")), s.shots ?? [])
            var said: [Answer] = [], hint: String?
            for (i, l) in (s.lines ?? []).enumerated() {
                var a = await t.ask(hint.map { "(A hint from the teacher, only if it fits: \($0))\n\(l)" } ?? l); a.hint = hint; said.append(try add(a, s, "talk")); hint = nil
                if let h = s.teacher, h.after.contains(i + 1) {
                    let talk = said.suffix(3).map { "Learner: \($0.asked.split(separator: "\n").last ?? "")\nAama: \($0.said)" }.joined(separator: "\n")
                    let x = try add(await Talk(h.instructions).ask(talk, most: 40, warmth: 0.2), s, "teacher"); let aim = x.said.replacingOccurrences(of: "Aim:", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                    hint = aim.isEmpty || aim.lowercased().hasPrefix("none") ? nil : aim
                }
            }
            talks[s.id] = said
        case "notes": let a = try add(await Talk(s.instructions).ask((talks[s.of ?? 0] ?? []).map { "They: \($0.asked)\nI: \($0.said)" }.joined(separator: "\n"), most: 130, warmth: 0.2), s, "notes"); kept[s.of ?? 0] = a.said
        case "pass":
            let theirs = notes(kept[1] ?? "", "They"); let a = try add(await Talk(s.instructions).ask(theirs.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n"), most: 12, warmth: 0), s, "pass")
            passed = a.said.split { !$0.isNumber }.compactMap { Int($0) }.filter { theirs.indices.contains($0 - 1) }.map { theirs[$0 - 1] }
        default: _ = try add(await Talk(s.instructions).ask(s.line ?? "", most: 90, warmth: 0.9), s, s.do)
        }
    }
    let t = r.answers.filter { $0.kind == "talk" && $0.wentWrong == nil }, mid = { (x: [Int]) in x.isEmpty ? -1 : x.sorted()[x.count / 2] }
    print("\nDONE: \(r.answers.count) of \(cases.questions) asked, \(r.answers.filter { $0.wentWrong != nil }.count) went wrong. In a talk, the first word came after \(mid(t.compactMap(\.firstWordMs))) ms and the whole answer after \(mid(t.map(\.wholeMs))) ms, half of them sooner.\nKept in \(file.lastPathComponent)")
}

@main struct Apple {
    static func main() async {
        let a = CommandLine.arguments
        switch a.count > 1 ? a[1] : "" {
        case "check": exit(check() ? 0 : 3)
        case "first": print(await Talk("You are a mother at home in Nepal. Answer in one short sentence.").ask("I'm back home").firstWordMs ?? -1)
        case "all" where a.count > 3: do { try await all(JSONDecoder().decode(Cases.self, from: Data(contentsOf: URL(filePath: a[2]))), to: URL(filePath: a[3])) } catch { print("STOPPED: \(plain(error))"); exit(4) }
        default: print("check, first, or all <cases> <results>"); exit(2)
        }
    }
}
