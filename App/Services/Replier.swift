import FoundationModels
import NepaliCore

/// What someone says back when a learner's own words lead nowhere in the scene. Apple's model reads only English here:
/// what the learner did, and what each line on the list means. It picks one, and it can't write one.
struct Replier: Sendable {
    let keys: [String], content: Content
    init(_ scene: String, _ c: Content = .shared) {
        content = c
        keys = scene == "taxi" ? ["what", "tell", "taxi.soft2", "taxi.no", "taxi.soft1"] : ["what", "fair", "more"]
    }
    /// Without Apple's model, or when nothing fits, they ask what was meant.
    func reply(to m: Meanings.Meaning, who: String) async -> Line {
        let lines = keys.compactMap { content.lines[$0] }, usual = lines[0]
        guard let you = m.you, SystemLanguageModel.default.isAvailable else { return usual }
        do {
            let ids = lines.indices.map { "line\($0)" }
            let schema = try GenerationSchema(root: DynamicGenerationSchema(name: "Reply", anyOf: ids), dependencies: [])
            let session = LanguageModelSession(instructions: "You are \(who). Someone learning the language speaks to you. Pick the line you'd naturally answer with. If none truly answers them, pick line0.\n" + zip(ids, lines).map { "\($0): \($1.en)" }.joined(separator: "\n"))
            let id = try await session.respond(to: "They \(you).", schema: schema, options: GenerationOptions(sampling: .greedy)).content.value(String.self)
            return ids.firstIndex(of: id).map { lines[$0] } ?? usual
        } catch { return usual }
    }
}
