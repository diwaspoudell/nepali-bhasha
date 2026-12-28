import Foundation
import FoundationModels
import NaturalLanguage

// Asks the model that Apple built into this Mac the forty questions of cases.json, the way Nepali Teacher would on an iPhone, and keeps what it said and how long it took.
// apple check      what this Mac is and whether the model is there (ends with 3 when it isn't)
// apple first      one question in a process of its own: how long the first word takes after a fresh start
// apple all <cases.json> <results.json>      "pretend" as a fourth word tries the way through without any model

struct Cases: Decodable {
    struct Teacher: Decodable { let after: [Int], instructions: String }
    struct Step: Decodable { let id: Int, `do`: String, who: String?, instructions: String, shots: [[String]]?, lines: [String]?, line: String?, of: Int?, teacher: Teacher?, way: String?, again: Bool?, with: [String]?, facts: [String]? }
    let questions: Int, steps: [Step]
}
struct Answer: Codable { var step: Int, way: String?, kind: String, who: String?, asked: String, said: String, hint: String?, firstWordMs: Int?, wholeMs: Int, wentWrong: String?, secondTry: String?, dropped: String? }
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
    private var before: [[String]] = []   // what was said so far, to go back one step when an answer is dropped
    init(_ instructions: String, _ shots: [[String]] = []) { self.instructions = instructions; self.shots = shots; session = pretend ? nil : make(.default); session?.prewarm() }

    private func make(_ m: SystemLanguageModel) -> LanguageModelSession {
        let text = { (s: String) in [Transcript.Segment.text(Transcript.TextSegment(content: s))] }
        var t: [Transcript.Entry] = [.instructions(Transcript.Instructions(segments: text(instructions), toolDefinitions: []))]
        for s in shots + before { t.append(.prompt(Transcript.Prompt(segments: text(s[0])))); t.append(.response(Transcript.Response(assetIDs: [], segments: text(s[1])))) }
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
        var a = Answer(step: 0, way: nil, kind: "", who: nil, asked: line, said: "", hint: nil, firstWordMs: nil, wholeMs: 0, wentWrong: nil, secondTry: nil, dropped: nil)
        guard let session else { a.said = "I heard: \(line.prefix(40))"; a.firstWordMs = 1; a.wholeMs = 2; return a }
        let began = Date.now
        do { (a.said, a.firstWordMs, a.wholeMs) = try await once(session, line, most, warmth) } catch {
            a.wentWrong = plain(error); a.wholeMs = ms(began)
            // Would it have answered with Apple's softer guard, the one for working with given text?
            if let r = try? await once(make(SystemLanguageModel(guardrails: .permissiveContentTransformations)), line, most, warmth) { a.secondTry = r.0 }
        }
        a.said = a.said.replacingOccurrences(of: #"\s*[(\[][^)\]]*[)\]]\s*"#, with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines) // a remark in brackets is nothing anybody says
        if a.wentWrong == nil { before.append([line, a.said]) }
        return a
    }
    /// The same as ask, but an answer that opens by repeating their word as a question is dropped once, when one of the last two did so too. Nothing is put in its place by hand: the model answers again, told what to leave.
    func askFresh(_ line: String, theirs: String) async -> Answer {
        let echo = { (said: String, line: String) in
            guard let end = said.firstIndex(where: { ".?!".contains($0) }), said[end] == "?" else { return false }
            let stems = { (s: String) in Set(s.lowercased().split { !$0.isLetter }.filter { $0.count > 3 }.map { $0.prefix(4) }) }
            return said[..<end].split(separator: " ").count <= 5 && !stems(String(said[..<end])).isDisjoint(with: stems(line))
        }
        let recent = before.suffix(2).contains { echo($0[1], $0[0]) }
        var a = await ask(line); guard recent, a.wentWrong == nil, session != nil, echo(a.said, theirs) else { return a }
        let first = a; before.removeLast(); session = make(.default)
        a = await ask("(Don't start with their word this time.) " + line); a.dropped = first.said; a.wholeMs += first.wholeMs; a.asked = line
        return a
    }
}

/// The three facts nearest to a line, by Apple's own measure for the meaning of English sentences, which every iPhone has too. Nothing when none is near.
func near(_ line: String, _ facts: [String], most: Int = 3) -> [String] {
    guard let e = NLEmbedding.sentenceEmbedding(for: .english) else { return [] }
    return facts.map { ($0, e.distance(between: line.lowercased(), and: $0.lowercased(), distanceType: .cosine)) }.filter { $0.1 < 1.1 }.sorted { $0.1 < $1.1 }.prefix(most).map(\.0)
}

func check() -> Int32 {
    print("This Mac: macOS \(version), \(chip), \(memory) GB of memory")
    guard system.majorVersion >= 27 || pretend else { print("STOPPED: this test needs macOS 27 or later. The model in macOS \(system.majorVersion) is an older one. Nothing was changed."); return 3 }
    let m = SystemLanguageModel.default
    switch m.availability {
    case .available: let k = model(); print("Apple's model: \(k.name), room for \(k.context) tokens"); return 0
    case .unavailable(.deviceNotEligible): print("STOPPED: this Mac can't run Apple's model (not eligible). Nothing was changed.")
    case .unavailable(.appleIntelligenceNotEnabled): print("STOPPED: Apple Intelligence is off on this Mac. Its owner can turn it on in System Settings, then run this again. Nothing was changed.")
    case .unavailable(.modelNotReady): print("STOPPED: Apple's model isn't ready, it's probably still being fetched by macOS. Nothing was changed."); return pretend ? 0 : 5
    case .unavailable(let other): print("STOPPED: Apple's model isn't there (\(other)). Nothing was changed.")
    }
    return pretend ? 0 : 3
}

func notes(_ s: String, _ letter: String) -> [String] { s.split(separator: "\n").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: " -*•\"")) }.filter { $0.hasPrefix(letter + ":") }.map { $0.dropFirst(letter.count + 1).trimmingCharacters(in: .whitespaces) } }

func all(_ cases: Cases, to file: URL) async throws {
    let k = pretend ? ("pretend", 0) : model()
    var r = Results(macOS: version, chip: chip, memoryGB: memory, model: k.0, context: k.1, language: Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "?", pretend: pretend, firstWordInFreshProcessMs: [], answers: [])
    var talks: [Int: [Answer]] = [:], kept: [Int: String] = [:]
    func save() throws { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]; try e.encode(r).write(to: file) }
    func add(_ x: Answer, _ step: Cases.Step, _ kind: String) throws -> Answer {
        var a = x; a.step = step.id; a.kind = kind; a.who = step.who; r.answers.append(a); try save()
        print("\(r.answers.count)/\(cases.questions)  \(a.asked.split(separator: "\n").last ?? "")\n      \(a.wentWrong.map { "WENT WRONG: " + $0 } ?? a.said.replacingOccurrences(of: "\n", with: "\n      "))   [\(a.firstWordMs.map(String.init) ?? "-") ms, \(a.wholeMs) ms]"); return a
    }
    for s in cases.steps {
        switch s.do {
        case "talk":
            let mine = kept[1].map { n in (notes(n, "They").map { "They told you (2 days ago): " + $0 } + notes(n, "I").map { "You told them (2 days ago): " + $0 }).joined(separator: "\n- ") } ?? ""
            let t = Talk(s.instructions.replacingOccurrences(of: "{notes of 1}", with: mine.isEmpty ? "nothing" : mine).replacingOccurrences(of: "{passed on}", with: "nothing"), s.shots ?? [])
            var said: [Answer] = [], hint: String?
            for (i, l) in (s.lines ?? []).enumerated() {
                if s.again == true { let w = s.with?[i] ?? s.facts.map { f in let n = near(l, f); return n.isEmpty ? "" : "(You know: \(n.joined(separator: " ")))" } ?? ""; var a = await t.askFresh(w.isEmpty ? l : "\(w)\n\(l)", theirs: l); a.way = s.way; a.hint = w.isEmpty ? nil : w; a.asked = l; said.append(try add(a, s, "talk")); continue }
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
            let theirs = notes(kept[1] ?? "", "They"); _ = try add(await Talk(s.instructions).ask(theirs.enumerated().map { "\($0 + 1). \($1)" }.joined(separator: "\n"), most: 12, warmth: 0), s, "pass")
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
        case "check": exit(check())
        case "first": print(await Talk("You are a mother at home in Nepal. Answer in one short sentence.").ask("I'm back home").firstWordMs ?? -1)
        case "all" where a.count > 3: do { try await all(JSONDecoder().decode(Cases.self, from: Data(contentsOf: URL(filePath: a[2]))), to: URL(filePath: a[3])) } catch { print("STOPPED: \(plain(error))"); exit(4) }
        default: print("check, first, or all <cases> <results>"); exit(2)
        }
    }
}
