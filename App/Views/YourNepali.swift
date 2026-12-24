import NepaliCore
import SwiftUI

/// What you own, from word to sentence, and when it comes back.
struct YourNepali: View {
    @Environment(Store.self) private var store
    @State private var asked = ""
    @State private var found: PhrasebookLine?
    @State private var looked = false
    @State private var editing: String?
    @State private var typed = ""
    private var today: Int { Learner.day() }
    private let content = Content.shared

    var body: some View {
        NavigationStack {
            List {
                Section { Text(summary) }.listRowBackground(Color.clear)
                Section("What you call people") {
                    ForEach([("mother", "Your partner's mother"), ("father", "Your partner's father"), ("driver", "A taxi driver")], id: \.0) { key, label in
                        Menu {
                            ForEach(AddressTerm.options[key] ?? [], id: \.self) { o in Button(o) { store.change { $0.setTerm(key, o) } } }
                            Button("Type my own…") { typed = ""; editing = key }
                        } label: {
                            LabeledContent(label) { Text(store.learner.terms[key] ?? "Not asked yet").foregroundStyle(.secondary) }
                        }
                    }
                }
                ForEach(families, id: \.self) { f in
                    Section(content.can[f] ?? f) {
                        ForEach(content.items.filter { $0.family == f && !$0.isListening }) { raw in
                            let i = store.learner.said(raw)
                            Button { Task { await Player.shared.say(i.ne == raw.ne ? i.ne : AddressTerm("No term").adapt(raw.ne, for: raw.scene == "dinner" ? "mother" : "driver")) } } label: {
                                LabeledContent { Text(state(raw)).font(.subheadline) } label: { Text(i.ne).font(.title3).foregroundStyle(store.learner.strength(raw.id) > 0 ? .primary : .secondary) }
                            }.buttonStyle(.plain).accessibilityLabel("\(i.en). \(state(raw))")
                        }
                    }
                }
                Section("Need a line now?") {
                    TextField("Say what you mean in English", text: $asked).submitLabel(.search).onSubmit { Task { found = await Finder().line(for: asked); looked = true; if let found { await Player.shared.say(found.ne) } } }
                    if let found { let shown = shownLine(found); VStack(alignment: .leading) { Text(shown.ne).font(.title2); Text(shown.ro).foregroundStyle(.secondary); Text(shown.en).font(.subheadline).foregroundStyle(.secondary) } }
                    else if looked { Text("No line for that yet.").foregroundStyle(.secondary) }
                }
            }
            .scrollContentBackground(.hidden).background(Color("Night")).navigationTitle("Your Nepali")
            .alert("What do you call them?", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
                TextField("Your own words", text: $typed)
                Button("Save") { if let key = editing, !typed.trimmingCharacters(in: .whitespaces).isEmpty { store.change { $0.setTerm(key, typed.trimmingCharacters(in: .whitespaces)) } }; editing = nil }
                Button("Cancel", role: .cancel) { editing = nil }
            }
        }
    }
    /// A phrasebook line with the learner's own terms in it.
    private func shownLine(_ l: PhrasebookLine) -> Line {
        var out = l.line
        for key in ["mother", "driver"] where store.learner.terms[key] != nil { out = AddressTerm(store.learner.terms[key]!).adapt(out, for: key) }
        return out
    }
    private var families: [String] { content.items.map(\.family).reduce(into: []) { if !$0.contains($1), content.can[$1] != nil, $1 != "ear" { $0.append($1) } } }
    private var summary: String {
        let t = store.learner.tally
        return t.isEmpty ? "Nothing yet. That changes tonight." : "You can say \(t)."
    }
    private func state(_ i: Item) -> String {
        guard let m = store.learner.memory[i.id] else { return i.level == .word ? "" : "Next step" }
        let d = m.due - today
        if m.strength < 2 { return "Still shaky" }
        if d <= 0 { return "Fading, due today" }
        return d == 1 ? "Back tomorrow" : d < 7 ? "Back on " + Date.now.addingTimeInterval(Double(d) * 86400).formatted(.dateTime.weekday(.wide)) : "Back in \(max(1, Int((Double(d) / 7).rounded()))) weeks"
    }
}
