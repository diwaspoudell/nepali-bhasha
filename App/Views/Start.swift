import NepaliCore
import SwiftUI

/// The first opening. It leads to one place only: a talk with the family. Nothing on the way pretends to be one.
struct Start: View {
    enum Step: Equatable { case hello, speaks, she, he }
    let done: () -> Void
    @Environment(Store.self) private var store
    @State var step = Step.hello
    @State private var reel = Reel()

    var body: some View {
        ZStack(alignment: .bottom) {
            FilmView(reel: reel).overlay(Color.black.opacity(step == .hello ? 0.25 : 0.72)).ignoresSafeArea().accessibilityHidden(true)
            ViewThatFits(in: .vertical) { page; ScrollView { page }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }.background(alignment: .bottom) { if step == .hello { Shade() } }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).background(Color("Night"))
        .onChange(of: step, initial: true) { reel.look(step == .he ? "f-tea" : "v-tea", zoom: step == .hello ? 1.02 : 1.08) }
    }
    @ViewBuilder private var page: some View {
        VStack(alignment: .leading, spacing: 16) {
            switch step {
            case .hello:
                title("Talk Nepali with family")
                Text("You talk, and they answer what you said. None of it is written beforehand. They remember you, and they help when you're stuck.").fixedSize(horizontal: false, vertical: true)
                Button("Start") { step = .speaks }.buttonStyle(BigButton()).padding(.top, 4)
            case .speaks:
                title("How much Nepali do you speak?")
                ForEach(Speaks.allCases) { s in Button { store.family { $0.speaks = s }; step = .she } label: { VStack(alignment: .leading, spacing: 3) { Text(s.name).font(.body.weight(.semibold)); Text(s.note).font(.footnote).opacity(0.88) }.frame(maxWidth: .infinity, alignment: .leading) }.buttonStyle(Row()) }
                Text("They'll go by how it really goes. You can change this later.").font(.footnote).opacity(0.85)
            case .she: Who(they: "she") { k in store.family { $0.kin["mother"] = k }; step = .he }.id("she")
            case .he: Who(they: "he") { k in store.family { $0.kin["father"] = k }; done() }.id("he")
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.top, 24).padding(.bottom, 14).id(step).transition(.comes)
    }
    private func title(_ t: String) -> some View { Text(t).font(.largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader) }
}

/// A choice with a line under it.
private struct Row: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.multilineTextAlignment(.leading).padding(.horizontal, 18).padding(.vertical, 13).frame(minHeight: 62).background(Color.cream.opacity(0.13), in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(Color.cream.opacity(0.32)) }.opacity(c.isPressed ? 0.7 : 1).contentShape(.rect(cornerRadius: 20))
    }
}
extension Speaks {
    var name: String { switch self { case .new: "Nothing yet, or a few words"; case .some: "I follow more than I can say"; case .well: "I speak it" } }
    var note: String { switch self { case .new: "Short, easy sentences, with what they mean"; case .some: "Easy sentences, and help when you want it"; case .well: "They talk the way they always do" } }
}

/// While the model comes in: how far it is, and something to do that says what it is. The download goes on when the app is closed.
struct Arriving: View {
    let on: () -> Void, warm: () -> Void, you: () -> Void
    @Environment(Store.self) private var store
    @State private var reel = Reel()
    private var s: Supplies { .shared }
    private var name: String { store.family.called("mother") ?? "her" }

    var body: some View {
        ZStack(alignment: .bottom) {
            FilmView(reel: reel).overlay(Color.black.opacity(0.4)).ignoresSafeArea().accessibilityHidden(true)
            ViewThatFits(in: .vertical) { page; ScrollView { page }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }.background(alignment: .bottom) { Shade() }
            VStack { HStack { Spacer(); Corner("You", go: you) }.padding(.horizontal, 14).padding(.top, 8); Spacer() }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).background(Color("Night")).onAppear { reel.look("v-tea", zoom: 1.06) }
    }
    private var page: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(s.state == .ready ? "They're ready" : "One thing first").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
            switch s.state {
            case .missing:
                Text("What they say is made up on this iPhone, and nothing you say leaves it. For that, a model has to come here once: 3.9 GB, over Wi-Fi.").fixedSize(horizontal: false, vertical: true)
                Button("Get it") { s.fetch() }.buttonStyle(BigButton()).padding(.top, 2)
            case .coming(let f):
                ProgressView(value: f).accessibilityLabel("On its way")
                Text("\(f * 3.9, format: .number.precision(.fractionLength(1))) of 3.9 GB. You can close the app, it goes on by itself.").monospacedDigit().fixedSize(horizontal: false, vertical: true)
                aside
                Button("Stop the download") { s.stop() }.font(.callout.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
            case .checking: HStack(spacing: 12) { ProgressView(); Text("It's here. Checking that it's whole.") }.frame(minHeight: 54); aside
            case .stopped(let why): Text(why).fixedSize(horizontal: false, vertical: true); Button("Go on") { s.fetch() }.buttonStyle(BigButton()); aside
            case .ready:
                Text("Say whatever you like. If a line of theirs sounds odd, tap \u{201C}That sounds off\u{201D}.").fixedSize(horizontal: false, vertical: true)
                Button("Sit down with \(name)", action: on).buttonStyle(BigButton()).padding(.top, 2)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.top, 60).padding(.bottom, 12)
    }
    private var aside: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button("Practise set lines meanwhile", action: warm).buttonStyle(BigButton(quiet: true))
            Text("Those lines are fixed, for warming up. The real talk starts when this is here.").font(.footnote).opacity(0.88).fixedSize(horizontal: false, vertical: true)
        }.padding(.top, 2)
    }
}

/// Home: the two of them. A tap, and you're talking.
struct People: View {
    let talk: (Place) -> Void, you: () -> Void
    @Environment(Store.self) private var store
    private let home = Remembered.home

    var body: some View {
        VStack(spacing: 2) { ForEach(TalkRules.shared.places) { p in Half(place: p, name: store.family.called(p.voice), last: last(p.person), new: home.growth.who == p.person ? home.afterTalk(store.family.wish.wants ?? []) : nil) { talk(p) } } }
            .ignoresSafeArea()
            .overlay(alignment: .topTrailing) { Corner("You", go: you).padding(.horizontal, 14).padding(.top, 8) }
            .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).background(Color("Night"))
    }
    /// The newest thing this one remembers.
    private func last(_ who: String) -> String? { home.memory.all.last { $0.by == "them" && $0.knows.contains(who) && $0.via != "aama" && $0.via != "buwa" && !$0.en.isEmpty }?.en }

    private struct Half: View {
        let place: Place, name: String?, last: String?
        /// What they managed in the talk just now, for the first time.
        let new: String?, go: () -> Void
        @State private var reel = Reel()
        var body: some View {
            Button(action: go) {
                ZStack(alignment: .bottomLeading) {
                    FilmView(reel: reel).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(name ?? (place.voice == "father" ? "The man at the table" : "The woman in the kitchen")).font(.largeTitle.weight(.bold))
                        if let new { Text(new).font(.callout.weight(.medium)).lineLimit(6).minimumScaleFactor(0.8) } else if let last { Text("Remembers: \(last)").font(.callout).opacity(0.92).lineLimit(2) }
                        Label("Talk", systemImage: "mic.fill").font(.body.weight(.semibold)).padding(.horizontal, 20).frame(minHeight: 48).foregroundStyle(Color(hex: 0x16050B)).background(Color.cream, in: .capsule).padding(.top, 6)
                    }.multilineTextAlignment(.leading).padding(.horizontal, 22).padding(.bottom, place.voice == "father" ? 40 : 18).frame(maxWidth: .infinity, alignment: .leading).background(alignment: .bottom) { Shade() }
                }.contentShape(.rect).clipped()
            }.buttonStyle(.plain).accessibilityElement(children: .combine).accessibilityLabel("Talk with \(name ?? (place.voice == "father" ? "the man at the table" : "the woman in the kitchen"))").accessibilityValue(new ?? "").onAppear { reel.look(place.picture, zoom: 1.02) }
        }
    }
}

struct Corner: View {
    let text: String, go: () -> Void
    init(_ t: String, go: @escaping () -> Void) { text = t; self.go = go }
    var body: some View { Button(text, action: go).font(.subheadline.weight(.semibold)).padding(.horizontal, 18).frame(minHeight: 44).background(.ultraThinMaterial, in: .capsule) }
}
extension Place { var voice: String { person == "buwa" ? "father" : "mother" } }
extension Family {
    /// The word the learner gave for them, in Latin letters. Nobody gets a word that wasn't given.
    func called(_ voice: String) -> String? { kin[voice]?.callword().map { $0.ro.prefix(1).uppercased() + $0.ro.dropFirst() } }
}
