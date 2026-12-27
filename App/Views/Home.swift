import NepaliCore
import SwiftUI

/// Between scenes: the one that comes next, why it's that one, and how much may be new in it. Nothing here counts days or calls anyone back.
struct Home: View {
    let offers: [Standing.Offer], play: (Situation) -> Void, talk: () -> Void, you: () -> Void
    @Environment(Store.self) private var store
    @State private var reel = Reel()
    @State private var skipped = 0
    private let c = Situations.shared
    private var isReady: Bool { Supplies.shared.state == .ready }
    private var offer: Standing.Offer { offers[skipped % offers.count] }

    var body: some View {
        let s = c[offer.id]!
        GeometryReader { g in
            ZStack(alignment: .bottom) {
                FilmView(reel: reel).overlay(Color.black.opacity(0.4)).ignoresSafeArea().accessibilityHidden(true)
                ViewThatFits(in: .vertical) { page(s); ScrollView { page(s) }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }
                    .frame(maxHeight: g.size.height * 0.88, alignment: .bottom).background(alignment: .bottom) { Shade() }
                VStack { HStack { Spacer(); Button("You", action: you).font(.subheadline.weight(.semibold)).padding(.horizontal, 18).frame(minHeight: 44).background(.ultraThinMaterial, in: .capsule).accessibilityHint("What you can do, your people and everything else") }.padding(.horizontal, 14); Spacer() }
            }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).background(Color("Night"))
        .onChange(of: offers.map(\.id)) { skipped = 0 }
        .onChange(of: offer.id, initial: true) { _, id in reel.look(c[id]!.picture(.rest), zoom: 1.06) }
    }
    private func page(_ s: Situation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(s.title).font(.largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader).id(s.id).transition(.comes)
            Text(s.where_).opacity(0.9).fixedSize(horizontal: false, vertical: true)
            Text(store.family.standing.why(offer)).fixedSize(horizontal: false, vertical: true)
            Pace { skipped = 0 }.padding(.top, 2)
            // The owner wants to talk, not to play lines: once they can answer by themselves, that comes first.
            if isReady { Button("Just talk, about anything", action: talk).buttonStyle(BigButton()).padding(.top, 2) }
            Button(isReady ? "Play this scene" : "Go in") { play(s) }.buttonStyle(BigButton(quiet: isReady)).padding(.top, isReady ? 0 : 2)
            if !isReady { Button("Just talk, about anything", action: talk).buttonStyle(BigButton(quiet: true)) }
            if offers.count > 1 { Button("Somewhere else") { skipped += 1 }.font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44) }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 12)
    }
}

/// How much is new each time. It can change at any moment, and nothing is lost by it.
struct Pace: View {
    var changed: () -> Void = {}
    @Environment(Store.self) private var store
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        let l = type >= .accessibility2 ? AnyLayout(VStackLayout(spacing: 4)) : AnyLayout(HStackLayout(spacing: 4))
        l { ForEach(Speed.allCases) { x in
            let isOn = store.family.standing.speed == x
            Button { store.family { $0.standing.speed = x }; changed() } label: { Text(x.name).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 46).foregroundStyle(isOn ? Color(hex: 0x1A0E10) : Color.cream).background(isOn ? Color.cream : .clear, in: .rect(cornerRadius: 23)).contentShape(.rect) }
                .buttonStyle(.plain).accessibilityAddTraits(isOn ? .isSelected : [])
        } }.padding(4).background(Color.cream.opacity(0.14), in: .rect(cornerRadius: 27)).accessibilityElement(children: .contain).accessibilityLabel("How much is new each time")
    }
}

/// What's true now, right after the first visit.
struct Noticed: View {
    let on: () -> Void
    @Environment(Store.self) private var store
    @State private var reel = Reel()
    var body: some View {
        ZStack {
            FilmView(reel: reel).overlay(Color.black.opacity(0.62)).ignoresSafeArea().accessibilityHidden(true)
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) { Text(store.family.standing.headline()).font(.largeTitle.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader); Abilities() }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 40)
                }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom, for: .alignment)
                Text("When you talk, I go by what you meant, in whatever words. I can't judge your accent.").font(.footnote).opacity(0.85).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12)
                Button("Go on", action: on).buttonStyle(BigButton())
            }.padding(.horizontal, 22).padding(.bottom, 12)
        }
        .foregroundStyle(Color.cream).preferredColorScheme(.dark).background(Color("Night")).onAppear { reel.look("f-glad", zoom: 1.06) }
    }
}

/// Everything they can do, the surest first.
struct Abilities: View {
    @Environment(Store.self) private var store
    var body: some View {
        let rows = store.family.standing.rows()
        VStack(alignment: .leading, spacing: 16) {
            if rows.isEmpty { Text("We'll find out together.") }
            ForEach(rows) { r in VStack(alignment: .leading, spacing: 3) { Text(r.text).font(.body.weight(.medium)); Text(r.note).font(.footnote).opacity(0.85) }.accessibilityElement(children: .combine) }
        }
    }
}
