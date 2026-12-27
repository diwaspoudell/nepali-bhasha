import Foundation
import FoundationModels

// Is Apple's own model there on this Mac? Which one, how much it holds, which languages, and how quickly it answers.
@main struct Probe {
    static func main() async {
        let m = SystemLanguageModel.default
        print("AVAILABLE \(m.availability) languages \(m.supportedLanguages.map(\.maximalIdentifier).sorted())")
        print("NEPALI \(m.supportsLocale(Locale(identifier: "ne_NP"))) HINDI \(m.supportsLocale(Locale(identifier: "hi_IN")))")
        #if compiler(>=6.4)
        if #available(macOS 27, *) { print("VARIANT \(m.variant) context \(m.contextSize)") }
        #endif
        for p in ["Say hello in one short sentence.", "You are a mother at home in Nepal. Your grown-up child says: I'm so tired, work was long. Answer in one short, warm sentence."] {
            let a = Date.now; do { let r = try await LanguageModelSession().respond(to: p); print("SAID after \(Date.now.timeIntervalSince(a)) s: \(r.content)") } catch { print("NOT SAID: \(error)") }
        }
    }
}
