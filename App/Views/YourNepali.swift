import NepaliCore
import SwiftUI

/// What you own, from word to sentence, and when it comes back.
struct YourNepali: View {
    @Environment(Store.self) private var store
    @State private var asked = ""
    @State private var found: PhrasebookLine?
    @State private var looked = false
    @State private var editing: Asking?
    private var today: Int { Learner.day() }
    private let content = Content.shared

    var body: some View {
        NavigationStack {
            List {
                Section { Text(summary) }.listRowBackground(Color.clear)
                Section("What people are called") { host; ForEach(Person.allCases, id: \.self) { person($0) } }
                ForEach(families, id: \.self) { f in
                    Section(content.can[f] ?? f) { ForEach(content.items.filter { $0.family == f && !$0.isListening }) { row($0) } }
                }
                Section("Need a line now?") {
                    TextField("Say what you mean in English", text: $asked).submitLabel(.search).onSubmit { Task { found = await Finder().line(for: asked); looked = true; if let found, let l = store.learner.aloud(store.learner.mine(found.ne)) { await Player.shared.say(l) } } }
                    if let found { let shown = store.learner.mine(found.line); VStack(alignment: .leading) { Text(shown.ne).font(.title2); Text(shown.ro).foregroundStyle(.secondary); Text(shown.en).font(.subheadline).foregroundStyle(.secondary) } }
                    else if looked { Text("No line for that yet.").foregroundStyle(.secondary) }
                }
                Section { NavigationLink("Licences") { Licences() } }
            }
            .scrollContentBackground(.hidden).background(Color("Night")).navigationTitle("Your Nepali")
            .sheet(item: $editing) { q in
                ScrollView { NamePicker(question: q, now: store.learner.terms[q.key]) { v in store.change { $0.change(v, for: q.key) }; editing = nil }.padding(22) }
                    .foregroundStyle(Color.cream).presentationDetents([.medium, .large]).presentationBackground(Color("Night"))
            }
        }
    }
    private var host: some View {
        let q = content.host, v = store.learner.terms[q.key]
        return Button { editing = q } label: {
            LabeledContent { Text(q.options.first { $0.id == v }?.en ?? "You'll be asked").foregroundStyle(.secondary) } label: { Text("Whose family you eat with") }.contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Change it")
    }
    /// One person and the word for them. A tap asks again.
    private func person(_ p: Person) -> some View {
        var q = content.asking(p); q.ask = store.learner.family(q.ask)
        let name = p == .driver ? "A taxi driver" : store.learner.terms["host"] == nil ? "The \(p.rawValue)" : store.learner.family("Your partner's \(p.rawValue)")
        return Button { editing = q } label: {
            LabeledContent { Text(word(p)).foregroundStyle(.secondary) } label: { Text(name) }.contentShape(.rect)
        }.buttonStyle(.plain).accessibilityHint("Change the word")
    }
    private func word(_ p: Person) -> String {
        guard let a = store.learner.address(p) else { return "You'll be asked" }
        if a.isUnsure { return "Not sure yet" }
        return a.kind == .nobody ? (p == .father ? "Not there" : "No word") : a.ne
    }
    private func row(_ i: Item) -> some View {
        let me = store.learner, mine = me.said(i), s = state(i), has = me.strength(i.id) > 0
        return Button { Task { if let l = me.aloud(mine.ne) { await Player.shared.say(l) } } } label: {
            LabeledContent { Text(s).font(.subheadline) } label: { Text(mine.ne).font(.title3).foregroundStyle(has ? .primary : .secondary) }
        }.buttonStyle(.plain).accessibilityLabel("\(mine.en). \(s)")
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

/// What the makers of the listening ask everyone to pass on, word for word.
struct Licences: View {
    private static let text = Bundle.main.url(forResource: "LICENSES", withExtension: "txt").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
    var body: some View {
        ScrollView { Text(Self.text).font(.footnote).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(20) }
            .background(Color("Night")).navigationTitle("Licences").navigationBarTitleDisplayMode(.inline)
    }
}
