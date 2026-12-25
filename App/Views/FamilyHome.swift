import NepaliCore
import SwiftUI

/// Between calls. One thing to do, and below it what's theirs so far. Nothing here counts days, runs out or calls them back.
struct FamilyHome: View {
    let take: () -> Void, earlier: () -> Void
    @Environment(Store.self) private var store
    @State private var reel = Reel()
    @State private var sheet: Sheet?
    @State private var isOpen: Set<Theirs> = []
    private enum Sheet: String, Identifiable { case person, questions, path, licences; var id: String { rawValue } }
    private let c = Course.shared
    private var f: Family { store.family }

    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    next.padding(.top, max(40, g.size.height * 0.3))
                    person
                    lines
                    asked
                    more
                }.padding(.horizontal, 22).padding(.bottom, 30).frame(maxWidth: .infinity, alignment: .leading)
            }.scrollIndicators(.hidden)
            .background { ZStack(alignment: .top) { Color("Night"); FilmView(reel: reel).frame(height: (g.size.height + g.safeAreaInsets.top) * 0.62).overlay(Color.black.opacity(0.3)).mask(LinearGradient(stops: [.init(color: .black, location: 0.4), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom)) }.ignoresSafeArea().accessibilityHidden(true) }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark)
        .onAppear { reel.photo("me-phone") }
        .fullScreenCover(item: $sheet) { s in
            switch s {
            case .person: page { ScrollView { Meeting { who, word in store.family { f in if let who { f.change { $0.people = []; $0.pick(who, in: .people) } }; f.callword = word }; sheet = nil }.padding(22) } }
            case .questions: Questions { sheet = nil }.preferredColorScheme(.dark)
            case .path: page { FamilyPath() }
            case .licences: NavigationStack { Licences().toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { sheet = nil } } } }.preferredColorScheme(.dark)
            }
        }
    }
    private func page(@ViewBuilder _ inside: () -> some View) -> some View {
        VStack(alignment: .trailing, spacing: 0) { Button("Done") { sheet = nil }.font(.body.weight(.semibold)).frame(minWidth: 60, minHeight: 44).padding(.horizontal, 12); inside().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top) }
            .foregroundStyle(Color.cream).background(Color("Night")).preferredColorScheme(.dark)
    }

    private var next: some View {
        let t = FamilyCall.ahead(after: f.calls.last?.n ?? 0)
        return VStack(alignment: .leading, spacing: 12) {
            Text(t.title).font(.largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            Text(t.text).opacity(0.92).fixedSize(horizontal: false, vertical: true)
            Button(f.calls.last.map { $0.n < FamilyCall.made } ?? true ? "Take the call" : "Take it again", action: take).buttonStyle(BigButton()).padding(.top, 4)
        }
    }
    private var person: some View {
        let who = f.wish.people.first, word = f.word(in: c)
        return Button { sheet = .person } label: {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("On your calls").font(.footnote).opacity(0.85)
                    Text(c.standIn(f.wish) != nil ? "An older relative, for now" : who.map { c.label($0).capitalized1 } ?? "An older relative, until you say who").font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                    if let word { Text(word.ne).font(.nepali(22, relativeTo: .body)) }
                }
                Spacer(minLength: 12); Text(who == nil ? "Choose" : "Change").font(.footnote).opacity(0.85)
            }.padding(16).frame(maxWidth: .infinity).background(.white.opacity(0.1), in: .rect(cornerRadius: 18)).contentShape(.rect)
        }.buttonStyle(.plain)
    }
    @ViewBuilder private var lines: some View {
        let all = f.known(in: c)
        if !all.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                heading("What you say")
                ForEach(all) { k in
                    row(k.line, note: k.isAlone ? "On your own" : "With help so far", role: .you, sound: k.mine.sound(f.word(in: c)), showsEnglish: true)
                }
            }
        }
    }
    @ViewBuilder private var asked: some View {
        if !f.met.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                heading("What they ask you")
                ForEach(f.met, id: \.self) { t in
                    VStack(alignment: .leading, spacing: 0) {
                        row(t.line, note: "", role: c.relative(f.wish.lead?.who).face == "man" ? .father : .mother, sound: t.line.ne, showsEnglish: isOpen.contains(t))
                        if !isOpen.contains(t) { Button("What does it mean?") { withAnimation { _ = isOpen.insert(t) } }.font(.callout.weight(.semibold)).frame(minHeight: 44) }
                    }
                }
            }
        }
    }
    private func row(_ l: Line, note: String, role: Voices.Role, sound: String, showsEnglish: Bool) -> some View {
        Button { Task { await Player.shared.say(sound, as: role) } } label: {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) { Text(l.ne).font(.nepali(25)); Text(l.ro).font(.callout).opacity(0.9); if showsEnglish { Text(l.en).font(.callout).opacity(0.9) } }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 4) { Image(systemName: "speaker.wave.2").accessibilityHidden(true); if !note.isEmpty { Text(note).font(.footnote).opacity(0.85) } }
            }.padding(.vertical, 10).contentShape(.rect).overlay(alignment: .top) { Color.cream.opacity(0.22).frame(height: 0.5) }
        }.buttonStyle(.plain).accessibilityHint("Hear it")
    }
    private var more: some View {
        VStack(alignment: .leading, spacing: 0) {
            heading("More")
            if f.wish.next != nil { link("Say what you want to talk about", "A few questions, so that the calls after these fit you") { sheet = .questions } }
            link("Your path", "All twelve calls, in your order") { sheet = .path }
            link("The taxi, the dinner, camera and film", "The first version of this app, with everything you did there", go: earlier)
            link("Licences", "Who made the listening") { sheet = .licences }
            Text("Your voice and your answers stay on this iPhone. The voices and the people are computer-made.").font(.footnote).opacity(0.8).padding(.top, 14)
        }
    }
    private func heading(_ s: String) -> some View { Text(s).font(.title3.weight(.bold)).padding(.bottom, 10).accessibilityAddTraits(.isHeader) }
    private func link(_ t: String, _ sub: String, go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack { VStack(alignment: .leading, spacing: 2) { Text(t).font(.body.weight(.semibold)); Text(sub).font(.footnote).opacity(0.85) }.multilineTextAlignment(.leading); Spacer(minLength: 8); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).opacity(0.7).accessibilityHidden(true) }
                .padding(.vertical, 12).frame(minHeight: 56).contentShape(.rect).overlay(alignment: .top) { Color.cream.opacity(0.22).frame(height: 0.5) }
        }.buttonStyle(.plain)
    }
}
private extension String { var capitalized1: String { prefix(1).uppercased() + dropFirst() } }
