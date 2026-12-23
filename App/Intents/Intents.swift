import AppIntents
import SwiftUI
#if canImport(VisualIntelligence)
import VisualIntelligence
#endif

/// "How do I say I'm thirsty in Nepali Bhasha?" Answers come only from the checked phrase list.
struct PhraseEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Phrase"
    static let defaultQuery = PhraseQuery()
    let id: String, ne: String, ro: String, en: String
    init(_ p: Course.Phrase) { id = p.id; ne = p.ne; ro = p.ro; en = p.en.trimmingCharacters(in: .punctuationCharacters) }
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(en)", subtitle: "\(ne)") }
}
struct PhraseQuery: EntityStringQuery {
    func entities(for ids: [String]) async throws -> [PhraseEntity] { Course.shared.phrases.filter { ids.contains($0.id) }.map(PhraseEntity.init) }
    func entities(matching s: String) async throws -> [PhraseEntity] { await EnglishHelper(course: .shared).phrase(for: s).map { [PhraseEntity($0.phrase)] } ?? [] }
    func suggestedEntities() async throws -> [PhraseEntity] { Course.shared.phrases.map(PhraseEntity.init) }
}
struct HowToSay: AppIntent {
    static let title: LocalizedStringResource = "How to say it in Nepali"
    static let description = IntentDescription("Finds the Nepali line for something you'd say in English.")
    @Parameter(title: "Phrase") var phrase: PhraseEntity
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        // Siri's English voice can't read Devanagari, so it says the romanised line
        .result(dialog: IntentDialog(full: "\(phrase.ro)", supporting: "Here it is."), view: PhraseCard(ne: phrase.ne, ro: phrase.ro, en: phrase.en))
    }
}
struct PhraseCard: View {
    let ne, ro, en: String
    var body: some View { VStack(alignment: .leading, spacing: 2) { Text(ne).font(.system(size: 30, weight: .bold)); Text(ro).font(.system(size: 18)); Text(en).font(.system(size: 16)).foregroundStyle(.secondary) }.frame(maxWidth: .infinity, alignment: .leading).padding() }
}
struct SayItInEnglish: AppIntent {
    static let title: LocalizedStringResource = "Say it in English"
    static let description = IntentDescription("Opens straight to help, for the Action button in a real conversation.")
    static let openAppWhenRun = true
    @MainActor func perform() async throws -> some IntentResult { NotificationCenter.default.post(name: .openHelp, object: nil); return .result() }
}
struct BhashaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: HowToSay(), phrases: ["How do I say \(\.$phrase) in \(.applicationName)", "\(\.$phrase) in \(.applicationName)"], shortTitle: "How to say it", systemImageName: "text.bubble.fill")
        AppShortcut(intent: SayItInEnglish(), phrases: ["Help me with \(.applicationName)", "Say it in English with \(.applicationName)"], shortTitle: "Say it in English", systemImageName: "mic.fill")
    }
}

#if canImport(VisualIntelligence)
/// Lets the iPhone's own Visual Intelligence camera show the Nepali word for a thing.
struct ThingEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Nepali word"
    static let defaultQuery = ThingQuery()
    let id: String, ne: String, ro: String, en: String
    init(_ t: Course.Thing) { id = t.id; ne = t.ne; ro = t.ro; en = t.en }
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(ne)", subtitle: "\(ro): \(en)") }
}
struct ThingQuery: EntityQuery { func entities(for ids: [String]) async throws -> [ThingEntity] { Course.shared.things.filter { ids.contains($0.id) }.map(ThingEntity.init) } }
struct ThingLookup: IntentValueQuery {
    func values(for input: SemanticContentDescriptor) async throws -> [ThingEntity] {
        let l = input.labels.map { $0.lowercased() }
        return Course.shared.things.filter { t in l.contains { $0 == t.en || t.sees.contains($0.replacingOccurrences(of: " ", with: "_")) } }.map(ThingEntity.init)
    }
}
struct OpenThing: OpenIntent {
    static let title: LocalizedStringResource = "Open the Nepali word"
    @Parameter(title: "Word") var target: ThingEntity
    @MainActor func perform() async throws -> some IntentResult { Voice.shared.sayIfPossible(target.ne); return .result() }
}
#endif
