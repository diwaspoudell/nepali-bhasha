// Asks the iOS runtime itself what it supports for Nepali. Run by the "Nepali support" workflow.
import AVFoundation
import Speech
import Vision
import FoundationModels
import Translation

let voices = AVSpeechSynthesisVoice.speechVoices()
print("VOICES total \(voices.count); ne: \(voices.filter { $0.language.hasPrefix("ne") }.map { "\($0.language) \($0.name) \($0.identifier) q\($0.quality.rawValue)" }); hi: \(voices.filter { $0.language.hasPrefix("hi") }.map(\.name))")
print("VOICE LANGS", Set(voices.map(\.language)).sorted().joined(separator: " "))
let sf = SFSpeechRecognizer.supportedLocales().map(\.identifier).sorted()
print("SFSPEECH ne: \(sf.filter { $0.hasPrefix("ne") }) hi: \(sf.filter { $0.hasPrefix("hi") }) all: \(sf.joined(separator: " "))")
if #available(iOS 26, *) {
    print("TRANSCRIBER", await SpeechTranscriber.supportedLocales.map(\.identifier).sorted().joined(separator: " "))
    print("DICTATION", await DictationTranscriber.supportedLocales.map(\.identifier).sorted().joined(separator: " "))
    print("FM availability", SystemLanguageModel.default.availability)
    print("FM LANGS", SystemLanguageModel.default.supportedLanguages.map(\.maximalIdentifier).sorted().joined(separator: " "))
    print("FM supports ne", SystemLanguageModel.default.supportsLocale(Locale(identifier: "ne_NP")))
}
let r = VNRecognizeTextRequest(); r.recognitionLevel = .accurate
print("OCR", (try? r.supportedRecognitionLanguages())?.joined(separator: " ") ?? "error")
let c = VNClassifyImageRequest()
let ids = (try? c.supportedIdentifiers()) ?? []
print("CLASSIFY count", ids.count)
print("CLASSIFY", ids.joined(separator: " "))
let la = LanguageAvailability()
print("TRANSLATE", await la.supportedLanguages.map(\.maximalIdentifier).sorted().joined(separator: " "))
