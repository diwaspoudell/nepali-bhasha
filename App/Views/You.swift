import NepaliCore
import SwiftUI

/// Everything about the learner in one place: what they can do and say, who their people are, what they want, and the tools beside the scenes.
struct You: View {
    let again: () -> Void, practise: () -> Void, done: () -> Void
    @Environment(Store.self) private var store
    @State private var sheet: Sheet?
    private enum Sheet: Identifiable, Hashable { case kin(String), abilities, wants, understood, lens, film, heard, remembered, quick, licences; var id: Self { self } }
    private let c = Situations.shared, course = Course.shared
    private var f: Family { store.family }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                part("Your Nepali") { Ease() }
                if !said.isEmpty { part("What you say") { ForEach(said, id: \.0) { id, l in row(id, l) } } }
                part("Your people") {
                    ForEach([("mother", "The woman in the kitchen"), ("father", "The man at the table")], id: \.0) { v, name in
                        let k = f.kin[v]
                        link(k.flatMap { x in x.who == "nobody" ? nil : course.relative(x.who).mine } ?? name, k?.callword()?.ne ?? (k == nil ? "You'll be asked when you sit down with them" : "No word yet"), isNepali: k?.callword() != nil) { sheet = .kin(v) }
                    }
                }
                part("What you want") {
                    if f.wish.asked.isEmpty { link("Say what you want Nepali for", "A few questions, so that the right scenes come first") { sheet = .wants } }
                    else { link("What I understood", course.isMade(f.wish) ? course.opening(f.wish) : "Everyday family talk, until you say more") { sheet = .understood }; if f.wish.open != nil { link("Answer the other questions", "They're still open") { sheet = .wants } } }
                }
                part("Your talks") {
                    if !Remembered.home.isEmpty { link("What they remember", "From your talks. You can make them forget") { sheet = .remembered } }
                    if Kept.all.contains(where: { !$0.turns.isEmpty }) { link("How quick they were", "The time each answer took") { sheet = .quick } }
                    if Remembered.home.isEmpty, Kept.all.isEmpty { Text("Nothing yet. It starts with your first talk.").font(.callout).opacity(0.88) }
                }
                part("Practise") {
                    link("Set lines", "Short scenes with fixed lines, to warm up. They aren't the talk", go: practise)
                    if store.family.standing.n > 0 { link("What you can do there", "From the set lines you've said") { sheet = .abilities } }
                    link("Name things around you", "A Nepali word, and the camera to find the thing") { sheet = .lens }
                    link("Film yourself", "Introduce yourself, and watch the first time beside the newest") { sheet = .film }
                    link("What I heard", "Your last answers, the way I wrote them down") { sheet = .heard }
                    link("Licences", "Who made the listening, the model and the voices") { sheet = .licences }
                }
                Text("Your voice and your answers stay on this iPhone. The voices and the people are computer-made, and nobody who grew up with Nepali has checked the lines yet.").font(.footnote).opacity(0.85)
            }.padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 30).frame(maxWidth: .infinity, alignment: .leading)
        }
        .safeAreaInset(edge: .top) { HStack { Spacer(); Button("Done", action: done).font(.body.weight(.semibold)).frame(minWidth: 60, minHeight: 44) }.padding(.horizontal, 14).background(Color("Night").opacity(0.94)) }
        .foregroundStyle(Color.cream).tint(Color.cream).background(Color("Night")).preferredColorScheme(.dark)
        .fullScreenCover(item: $sheet) { s in
            switch s {
            case .kin(let v): framed { ScrollView { Who(they: v == "father" ? "he" : "she") { k in store.family { $0.kin[v] = k }; sheet = nil }.padding(22) } }
            case .abilities: framed { ScrollView { VStack(alignment: .leading, spacing: 26) { Text("What you can do there").font(.title2.weight(.bold)); Abilities(); Pace(); Button("I know more than this") { sheet = nil; again() }.font(.body.weight(.semibold)).frame(minHeight: 44) }.padding(22).frame(maxWidth: .infinity, alignment: .leading) } }
            case .wants: Questions { sheet = nil }.preferredColorScheme(.dark)
            case .understood: Understood().preferredColorScheme(.dark)
            case .lens: framed { Lens() }
            case .film: framed { Rehearse() }
            case .heard: framed { Heard() }
            case .remembered: framed { Memories() }
            case .quick: framed { Quick() }
            case .licences: NavigationStack { Licences().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { sheet = nil } } } }.preferredColorScheme(.dark)
            }
        }
    }
    /// The lines they have said, the surest first.
    private var said: [(String, Line)] { c.lines.filter { f.standing.at($0.key) > 1 && !f.otherwise.contains($0.key) }.sorted { (-f.standing.at($0.key), $0.key) < (-f.standing.at($1.key), $1.key) }.map { ($0.key, $0.value) } }
    private func row(_ id: String, _ l: Line) -> some View {
        Button { Task { await Player.shared.say(l.ne) } } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) { Text(l.ne).font(.nepali(25)); Text(l.ro).font(.callout).opacity(0.9); Text(l.en).font(.callout).opacity(0.9) }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0); VStack(alignment: .trailing, spacing: 4) { Image(systemName: "speaker.wave.2").accessibilityHidden(true); Text(f.standing.at(id) > 2 ? "On your own" : "With help").font(.footnote).opacity(0.85) }
            }.padding(.vertical, 10).contentShape(.rect).overlay(alignment: .top) { line }
        }.buttonStyle(.plain).accessibilityHint("Hear it")
    }
    private var line: some View { Color.cream.opacity(0.22).frame(height: 0.5) }
    private func part(_ t: String, @ViewBuilder _ inside: () -> some View) -> some View { VStack(alignment: .leading, spacing: 0) { Text(t).font(.title2.weight(.bold)).padding(.bottom, 12).accessibilityAddTraits(.isHeader); inside() } }
    private func link(_ t: String, _ sub: String, isNepali: Bool = false, go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack { VStack(alignment: .leading, spacing: 2) { Text(t).font(.body.weight(.semibold)); Text(sub).font(isNepali ? .nepali(20, relativeTo: .body) : .footnote).opacity(0.88) }.multilineTextAlignment(.leading); Spacer(minLength: 8); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).opacity(0.7).accessibilityHidden(true) }
                .padding(.vertical, 12).frame(minHeight: 56).contentShape(.rect).overlay(alignment: .top) { line }
        }.buttonStyle(.plain)
    }
    private func framed(@ViewBuilder _ inside: () -> some View) -> some View {
        VStack(alignment: .trailing, spacing: 0) { Button("Done") { sheet = nil }.font(.body.weight(.semibold)).frame(minWidth: 60, minHeight: 44).padding(.horizontal, 14); inside().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top) }
            .foregroundStyle(Color.cream).background(Color("Night")).preferredColorScheme(.dark)
    }
}

/// How the learner says they speak. The talk itself goes by how it really goes.
struct Ease: View {
    @Environment(Store.self) private var store
    var body: some View {
        VStack(alignment: .leading, spacing: 0) { ForEach(Speaks.allCases) { x in
            let isOn = (store.family.speaks ?? .some) == x
            Button { store.family { $0.speaks = x } } label: { HStack { VStack(alignment: .leading, spacing: 2) { Text(x.name).font(.body.weight(.semibold)); Text(x.note).font(.footnote).opacity(0.88) }.multilineTextAlignment(.leading); Spacer(minLength: 8); if isOn { Image(systemName: "checkmark") } }.padding(.vertical, 12).frame(minHeight: 56).contentShape(.rect) }
                .buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : []).overlay(alignment: .top) { Color.cream.opacity(0.22).frame(height: 0.5) }
        } }
    }
}

/// The last answers as the listening wrote them down. Its spelling is a machine's.
struct Heard: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("What I heard").font(.title2.weight(.bold)).padding(.bottom, 8).accessibilityAddTraits(.isHeader)
                Text(Lately.shared.all.isEmpty ? "Nothing yet. Answer someone aloud, then look here." : "The newest first. The spelling is mine, not yours, and it's gone when you close the app.").font(.footnote).opacity(0.88).padding(.bottom, 14)
                ForEach(Lately.shared.all) { a in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(a.to).font(.footnote).opacity(0.88)
                        if !a.said.isEmpty { Text(a.said).font(.nepali(22)).fixedSize(horizontal: false, vertical: true) }
                        Text("\(a.note). \(a.seconds, format: .number.precision(.fractionLength(1))) seconds, loudness \(Int((a.loudest * 1000).rounded()))").font(.footnote).opacity(0.88)
                    }.padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading).overlay(alignment: .top) { Color.cream.opacity(0.22).frame(height: 0.5) }
                }
            }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
        }.accessibilityIdentifier("heard")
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

/// What each of them remembers of the free talks, word for word as they keep it, and the way to wipe it.
struct Memories: View {
    @State private var home = Remembered.home
    @State private var asks: String?
    @Environment(Store.self) private var store
    /// The word the learner gave for them. Nobody gets a word that wasn't given.
    private func name(_ who: String) -> String { if let r = store.family.kin[who == "buwa" ? "father" : "mother"]?.callword()?.ro { return r.prefix(1).uppercased() + r.dropFirst() }; return (who == "buwa" ? "The man at the table" : "The woman in the kitchen") }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                Text("What they remember").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
                Text("They keep this between your free talks, on this iPhone. Each of them knows only what you told them, or what the other one passed on.").opacity(0.9).fixedSize(horizontal: false, vertical: true)
                ForEach(TalkRules.shared.people.keys.sorted(), id: \.self) { who in
                    let kept = home.memory.all.filter { $0.knows.contains(who) }
                    if !kept.isEmpty {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            Text(name(who)).font(.title2.weight(.bold)).accessibilityAddTraits(.isHeader)
                            ForEach(Array(kept.reversed().enumerated()), id: \.offset) { _, k in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(k.by == "them" ? (k.via.map { $0 == who ? "You said" : "Heard from \(name($0))" } ?? (k.secret ? "You said, just between you two" : "You said")) : "They said").font(.footnote).opacity(0.8)
                                    if !k.ne.isEmpty { Text(k.ne.mixed(nepali: 19)).fixedSize(horizontal: false, vertical: true) }
                                    if !k.en.isEmpty { Text(k.en).font(k.ne.isEmpty ? .body : .callout).opacity(k.ne.isEmpty ? 1 : 0.85).fixedSize(horizontal: false, vertical: true) }
                                }.accessibilityElement(children: .combine)
                            }
                            Button("Make them forget") { asks = who }.font(.body.weight(.semibold)).frame(minHeight: 44)
                        }
                    }
                }
                if home.isEmpty { Text("Nothing yet.") }
            }.padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 30).frame(maxWidth: .infinity, alignment: .leading)
        }
        .confirmationDialog("They'll start over with you, as if you had just met.", isPresented: Binding { asks != nil } set: { if !$0 { asks = nil } }, titleVisibility: .visible) { Button("Forget", role: .destructive) { if let asks { home.forget(asks); Remembered.home = home } } }
    }
}

/// How long each answer in a free talk took on this iPhone, the newest first.
struct Quick: View {
    private let all = Kept.all.flatMap { $0.turns.reversed() }.filter { $0.first != nil }
    private func s(_ ms: Int?) -> String { ms.map { String(format: "%.1f s", Double($0) / 1000) } ?? "–" }
    private func middle(_ x: [Int]) -> Int? { x.isEmpty ? nil : x.sorted()[x.count / 2] }
    /// Everything as text, for the learner to send to whoever should look at it. Nothing goes anywhere by itself.
    private var written: String {
        Kept.all.map { t in "\(t.person), build \(t.app), \(t.prompt)\n" + t.turns.map { r in "You: \(r.heard)\nThey: \(r.reply)\n   meant: \(r.means); answered: \(r.plan); heard after \(s(gap(r))), written in \(s(r.ms))\(r.tries > 1 ? ", second try" : "")\(r.looked.map { ", \(s($0)) of it looking back" } ?? "")\(r.check.isEmpty ? "" : "; " + r.check.joined(separator: ", "))\(r.signs.isEmpty ? "" : "; " + r.signs.map(\.rawValue).joined(separator: ", "))" }.joined(separator: "\n") }.joined(separator: "\n\n") + "\n\nOpening and letting go of the model:\n" + Openings.all.reversed().joined(separator: "\n")
    }
    private func gap(_ r: Record) -> Int? { r.sound.map { $0 + (r.pause ?? 0) } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("How quick they were").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
                Text("Half of the answers could be heard \(s(middle(all.compactMap(gap)))) after you stopped talking, or sooner.").font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                ShareLink("Send these talks", item: written).font(.body.weight(.semibold)).frame(minHeight: 44)
                Text("Slowest \(s(all.compactMap(gap).max())). \(all.count) answers. \(Talker.room)").font(.footnote).opacity(0.88)
                if let o = Openings.all.last(where: { $0.contains("a talk began") || $0.contains("opened on") }) { Text(o).font(.footnote).opacity(0.88).fixedSize(horizontal: false, vertical: true) }
                ForEach(Array(all.enumerated()), id: \.offset) { _, r in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.reply).font(.nepali(20)).fixedSize(horizontal: false, vertical: true)
                        Text("Heard after \(s(gap(r))): \(s(r.pause)) until your words were there, \(s(r.sound)) until the voice. First sentence written in \(s(r.first)), all of it in \(s(r.ms))\(r.tries > 1 ? ", second try" : "").").font(.footnote).opacity(0.88).fixedSize(horizontal: false, vertical: true)
                    }.accessibilityElement(children: .combine)
                }
            }.padding(.horizontal, 22).padding(.top, 26).padding(.bottom, 30).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
