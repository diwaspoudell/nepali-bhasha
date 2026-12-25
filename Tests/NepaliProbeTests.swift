import AVFoundation
import Speech
import Testing
#if canImport(FoundationModels)
import FoundationModels
#endif
#if canImport(Translation)
import Translation
#endif

// A one-off probe: what Nepali does this iOS actually offer an app? It fails on purpose
// with the answers in the message, so CI prints them. Delete once HANDOFF records them.
// Run 45 got no Mac runner and was dropped before this ran, so it is being run again.
@Suite struct NepaliProbeTests {
    @Test func whatNepaliDoesIOSOffer() async {
        var out: [String] = []
        let voices = AVSpeechSynthesisVoice.speechVoices()
        out.append("voices total \(voices.count)")
        out.append("voices ne: \(voices.filter { $0.language.hasPrefix("ne") }.map { "\($0.language)/\($0.name)/\($0.quality.rawValue)" })")
        out.append("voices hi: \(voices.filter { $0.language.hasPrefix("hi") }.map { "\($0.language)/\($0.name)" })")
        out.append("voice for ne-NP: \(String(describing: AVSpeechSynthesisVoice(language: "ne-NP")?.language))")
        let locales = SFSpeechRecognizer.supportedLocales().map(\.identifier).sorted()
        out.append("speech locales total \(locales.count)")
        out.append("speech ne: \(locales.filter { $0.hasPrefix("ne") }) hi: \(locales.filter { $0.hasPrefix("hi") })")
        out.append("recognizer ne-NP: \(SFSpeechRecognizer(locale: Locale(identifier: "ne-NP")) != nil)")
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let m = SystemLanguageModel.default
            out.append("foundation availability: \(m.availability)")
            out.append("foundation languages: \(m.supportedLanguages.map(\.minimalIdentifier).sorted())")
        }
        #endif
        #if canImport(Translation)
        if #available(iOS 18.0, *) {
            let langs = await LanguageAvailability().supportedLanguages.map(\.minimalIdentifier).sorted()
            out.append("translation languages: \(langs)")
        }
        #endif
        Issue.record("PROBE \(out.joined(separator: " | "))")
    }
}
