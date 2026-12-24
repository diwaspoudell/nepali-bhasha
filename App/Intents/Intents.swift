import AppIntents
import NepaliCore
import SwiftUI

/// "How do I say stop here in Nepali Bhasha?" Answers come only from the checked list.
struct PhraseEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Phrase"
    static let defaultQuery = PhraseQuery()
    let id: String
    let ne: String
    let ro: String
    let en: String
    init(_ p: PhrasebookLine) { id = p.ne; ne = p.ne; ro = p.ro; en = p.en.trimmingCharacters(in: .punctuationCharacters) }
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(en)", subtitle: "\(ne)") }
}
struct PhraseQuery: EntityStringQuery {
    func entities(for ids: [String]) async throws -> [PhraseEntity] { Content.shared.phrasebook.filter { ids.contains($0.ne) }.map(PhraseEntity.init) }
    func entities(matching s: String) async throws -> [PhraseEntity] { await Finder().line(for: s).map { [PhraseEntity($0)] } ?? [] }
    func suggestedEntities() async throws -> [PhraseEntity] { Content.shared.phrasebook.map(PhraseEntity.init) }
}
struct HowToSay: AppIntent {
    static let title: LocalizedStringResource = "How to say it in Nepali"
    static let description = IntentDescription("Finds the Nepali line for something you'd say in English.")
    @Parameter(title: "Phrase") var phrase: PhraseEntity
    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        // Siri's English voice can't read Devanagari, so it says the romanised line
        .result(dialog: IntentDialog(full: "\(phrase.ro)", supporting: "Here it is."), view: VStack(alignment: .leading, spacing: 2) {
            Text(phrase.ne).font(.title.bold()); Text(phrase.ro); Text(phrase.en).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).padding())
    }
}
struct Shortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: HowToSay(), phrases: ["How do I say \(\.$phrase) in \(.applicationName)", "\(\.$phrase) in \(.applicationName)"], shortTitle: "How to say it", systemImageName: "text.bubble.fill")
    }
}
