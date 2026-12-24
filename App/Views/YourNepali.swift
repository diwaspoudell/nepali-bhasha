import NepaliCore
import SwiftUI

/// What you own, from word to sentence, and when it comes back.
struct YourNepali: View {
    @Environment(Store.self) private var store
    @State private var asked = ""
    @State private var found: PhrasebookLine?
    @State private var looked = false
    private var today: Int { Learner.day() }
    private let content = Content.shared

    var body: some View {
        NavigationStack {
            List {
                Section { Text(summary) }.listRowBackground(Color.clear)
                ForEach(families, id: \.self) { f in
                    Section(content.can[f] ?? f) {
                        ForEach(content.items.filter { $0.family == f && !$0.isListening }) { i in
                            Button { Task { await Player.shared.say(i.ne) } } label: {
                                LabeledContent { Text(state(i)).font(.subheadline) } label: { Text(i.ne).font(.title3).foregroundStyle(store.learner.strength(i.id) > 0 ? .primary : .secondary) }
                            }.buttonStyle(.plain).accessibilityLabel("\(i.en). \(state(i))")
                        }
                    }
                }
                Section("Need a line now?") {
                    TextField("Say what you mean in English", text: $asked).submitLabel(.search).onSubmit { Task { found = await Finder().line(for: asked); looked = true; if let found { await Player.shared.say(found.ne) } } }
                    if let found { VStack(alignment: .leading) { Text(found.ne).font(.title2); Text(found.ro).foregroundStyle(.secondary); Text(found.en).font(.subheadline).foregroundStyle(.secondary) } }
                    else if looked { Text("No checked line for that yet.").foregroundStyle(.secondary) }
                }
            }
            .scrollContentBackground(.hidden).background(Color("Night")).navigationTitle("Your Nepali")
        }
    }
    private var families: [String] { content.items.map(\.family).reduce(into: []) { if !$0.contains($1), content.can[$1] != nil, $1 != "ear" { $0.append($1) } } }
    private var summary: String {
        let parts = zip(Item.Level.allCases, ["word", "phrase", "sentence"]).compactMap { l, n in let k = store.learner.owned(l); return k == 0 ? nil : "\(k) \(n)\(k == 1 ? "" : "s")" }
        return parts.isEmpty ? "Nothing yet. That changes tonight." : "You can say \(parts.formatted(.list(type: .and)))."
    }
    private func state(_ i: Item) -> String {
        guard let m = store.learner.memory[i.id] else { return i.level == .word ? "" : "Next step" }
        let d = m.due - today
        if m.strength < 2 { return "Still shaky" }
        if d <= 0 { return "Fading, due today" }
        return d == 1 ? "Back tomorrow" : d < 7 ? "Back on " + Date.now.addingTimeInterval(Double(d) * 86400).formatted(.dateTime.weekday(.wide)) : "Back in \(max(1, Int((Double(d) / 7).rounded()))) weeks"
    }
}
