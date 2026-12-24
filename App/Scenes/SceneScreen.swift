import NepaliCore
import SwiftUI

/// A scene: someone in front of you, what they just said, and one thing to do.
struct SceneScreen: View {
    let night: Night, leave: () -> Void
    @Environment(\.scenePhase) private var phase
    private var play: Play { night.play }

    var body: some View {
        GeometryReader { g in
            let short = g.size.height < 640, all = g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom
            ZStack(alignment: .bottom) {
                Color(hex: night.inks.paper).ignoresSafeArea()
                VStack(spacing: 0) {
                    FilmView(reel: play.reel).frame(height: all * (short ? 0.58 : 0.62)).mask(LinearGradient(stops: [.init(color: .black, location: 0.8), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                    Spacer(minLength: 0)
                }.ignoresSafeArea().accessibilityHidden(true)
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 4) {
                        Button { leave() } label: { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 44, height: 44) }.accessibilityLabel("Leave")
                        Standing(night: night, short: short).padding(.top, 6)
                        Spacer(minLength: 0)
                    }.padding(.horizontal, 8).shadow(color: .black, radius: 7).shadow(color: .black, radius: 3)
                    Spacer(minLength: 0)
                }
                Bottom(play: play, short: short).frame(maxHeight: g.size.height * (short ? 0.76 : 0.68), alignment: .bottom)
            }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).statusBarHidden()
        .onChange(of: phase) { _, p in if p == .background { play.ears.stop() } }
    }
}

/// How it's going, above the picture: the fare and his patience, or what she calls you.
private struct Standing: View {
    let night: Night, short: Bool
    var body: some View {
        let _ = night.play.beat
        if !night.isHeadingHome {
            switch night.run {
            case .taxi(let t):
                let named = t.fare > 0 && t.phase != .catching && t.phase != .asking
                VStack(alignment: .leading, spacing: 0) {
                    if named { HStack(alignment: .firstTextBaseline, spacing: 6) { Text("रु").font(.nepali(26)); Text(t.fare.nepali).font(.nepali(short ? 42 : 52)).contentTransition(.numericText(value: Double(t.fare))) }.strikethrough(t.lost).animation(.snappy, value: t.fare).accessibilityElement(children: .ignore).accessibilityLabel("\(t.fare) rupees") }
                    if !t.isOver { Text(named ? t.moodText : "Taxi \(t.driver + 1) of 3").font(.subheadline).padding(.top, named ? 0 : 6) }
                }
            case .dinner(let d):
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 14) {
                        Text("तपाईं").opacity(d.isFamily ? 0.3 : 1 - d.closeness * 0.5); Text("तिमी").opacity(d.isFamily ? 1 : 0.16 + d.closeness * 0.6)
                    }.font(.nepali(short ? 26 : 33)).animation(.easeInOut(duration: 0.7), value: d.closeness)
                    Text(d.look).font(short ? .footnote : .subheadline).frame(maxWidth: short ? 110 : 142, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                }.accessibilityElement(children: .combine)
            case .seat: EmptyView()
            }
        }
    }
}

private struct Bottom: View {
    let play: Play, short: Bool
    var body: some View {
        ViewThatFits(in: .vertical) { inside; ScrollView { inside }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }
            .background(alignment: .bottom) {
                let p = Color(hex: play.role == .mother ? 0x04191A : play.role == .passenger ? 0x0B1030 : 0x16050B)
                LinearGradient(stops: [.init(color: p.opacity(0), location: 0), .init(color: p.opacity(0.78), location: 0.26), .init(color: p, location: 0.52)], startPoint: .top, endPoint: .bottom).padding(.top, -46).ignoresSafeArea()
            }
    }
    private var inside: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let c = play.caption { CaptionView(play: play, caption: c, short: short).padding(.bottom, short ? 6 : 12) }
            PanelView(play: play, short: short)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 12)
    }
}

private struct CaptionView: View {
    let play: Play, caption: Play.Caption, short: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 6) {
                line.font(.nepali(short ? 24 : 28)).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                Button { play.hearCaption() } label: { Image(systemName: "speaker.wave.2").frame(width: 44, height: 44) }.accessibilityLabel("Hear it again").padding(.trailing, -10)
            }
            if caption.isKnown, !caption.isOpen, !caption.hidesLast {
                Button("What did \(play.role == .mother ? "she" : play.role == .driver ? "he" : "they") say?") { play.openCaption() }.font(.subheadline).underline().frame(minHeight: 32)
            } else { let e = english; if !e.isEmpty { Text(e).font(.callout).opacity(0.86) } }
        }.shadow(color: .black, radius: 6).shadow(color: .black, radius: 2)
    }
    private var shown: [Line] { caption.hidesLast ? Array(caption.lines.dropLast()) : caption.lines }
    private var english: String { shown.map(\.en).joined(separator: " ") }
    @ViewBuilder private var line: some View {
        if caption.hidesLast { HStack(alignment: .center, spacing: 8) { if !shown.isEmpty { Text(shown.map(\.ne).joined(separator: " ")) }; Capsule().frame(width: 110, height: 4).accessibilityLabel("A fare, to catch by ear") } }
        else { Text(shown.map(\.ne).joined(separator: " ")) }
    }
}

private struct PanelView: View {
    let play: Play, short: Bool
    @State private var typed = ""
    var body: some View {
        switch play.panel {
        case .none: Color.clear.frame(height: short ? 90 : 150)
        case .tap(let label, let h): VStack(alignment: .leading, spacing: 14) { hint(h); Button(label) { play.settle(0) }.buttonStyle(BigButton()) }
        case .numbers(let q, let o, let h):
            VStack(alignment: .leading, spacing: 10) {
                hint(h); Text(q).font(.headline)
                HStack(spacing: 10) {
                    ForEach(o.indices, id: \.self) { i in
                        Button { play.settle(i) } label: { VStack(spacing: 0) { Text(o[i].nepali).font(.nepali(33)); Text(String(o[i])).font(.footnote.weight(.medium)).opacity(0.8) }.frame(maxWidth: .infinity).padding(.vertical, 7).background(.white.opacity(0.001), in: .rect(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.cream.opacity(0.45))) }.accessibilityLabel(String(o[i]))
                    }
                }
            }
        case .words(let q, let o, let h): VStack(alignment: .leading, spacing: 8) { hint(h); Text(q).font(.headline); rows(o.map { Choice($0) }) }
        case .choose(let o): rows(o)
        case .term(let q, let o, let h):
            VStack(alignment: .leading, spacing: 8) {
                hint(h); Text(q).font(.headline).fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 0) {
                    ForEach(o.indices, id: \.self) { i in
                        Button { play.settle(o[i]) } label: {
                            HStack { Text(o[i]).font(.body.weight(.semibold)); Spacer(minLength: 12) }.frame(minHeight: short ? 42 : 48).contentShape(.rect)
                        }.overlay(alignment: .top) { Color.cream.opacity(0.28).frame(height: 0.5) }
                    }
                }
                HStack(spacing: 10) {
                    TextField("Or type your own", text: $typed).textFieldStyle(.plain).submitLabel(.done)
                        .onSubmit { useTyped() }
                        .padding(.horizontal, 12).frame(minHeight: 44).background(.white.opacity(0.13), in: .rect(cornerRadius: 12))
                    Button("Use this") { useTyped() }.font(.body.weight(.semibold)).disabled(typed.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        case .make(let m): MakingView(play: play, m: m, short: short).id(m.id)
        }
    }
    private func useTyped() {
        let t = typed.trimmingCharacters(in: .whitespaces)
        if !t.isEmpty { typed = ""; play.settle(t) }
    }
    @ViewBuilder private func hint(_ h: String) -> some View { if !h.isEmpty { Text(h.mixed(nepali: 18)).font(.callout).opacity(0.92).fixedSize(horizontal: false, vertical: true) } }
    private func rows(_ o: [Choice]) -> some View {
        VStack(spacing: 0) {
            ForEach(o.indices, id: \.self) { i in
                Button { play.settle(i) } label: {
                    HStack { Text(o[i].label).font(.body.weight(.semibold)).multilineTextAlignment(.leading); Spacer(minLength: 12); if !o[i].note.isEmpty { Text(o[i].note).font(.footnote).opacity(0.8) } }.frame(minHeight: short ? 46 : 52).contentShape(.rect)
                }.overlay(alignment: .top) { Color.cream.opacity(0.28).frame(height: 0.5) }
            }
        }
    }
}

/// Say it, or build it from its sounds.
private struct MakingView: View {
    let play: Play, m: Making, short: Bool
    private var p: Prompt { m.prompt }
    private var live: Bool { play.ears.state == .listening }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !p.hint.isEmpty { Text(p.hint.mixed(nepali: 18)).font(short ? .subheadline : .callout).opacity(0.92).fixedSize(horizontal: false, vertical: true).padding(.bottom, 6) }
            Text(p.isNew ? p.line.en : p.cue).font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            hanging
            feedback.padding(.top, 2).padding(.bottom, 8)
            if m.isBusy || m.isDone { Color.clear.frame(height: 112) } else { controls }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: m.used.count).sensoryFeedback(.error, trigger: m.misses).sensoryFeedback(.success, trigger: m.isDone) { _, new in new }
    }

    private var size: CGFloat { let n = CGFloat(p.line.ne.unicodeScalars.filter { !"।?,!.".unicodeScalars.contains($0) }.count); return short ? max(24, min(42, 60 - n * 2)) : max(27, min(52, 74 - n * 2.4)) }
    private var hanging: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: Alignment(horizontal: .leading, vertical: .headline)) {
                HangingLine(level: live ? play.ears.level : 0)
                Text(written).font(.nepali(size)).alignmentGuide(.headline) { [rise = Headline.rise * scaled] d in d[.firstTextBaseline] - rise }.fixedSize(horizontal: false, vertical: true).accessibilityLabel(m.isShown || m.isDone ? p.line.ne : "Your line")
            }.padding(.top, size * (short ? 0.1 : 0.17)) // the strokes above the line need room below the English
            if m.isShown || m.isDone, play.showsRoman || p.isNew { Text(p.line.ro).font(.callout).opacity(0.8) }
        }
    }
    @ScaledMetric(relativeTo: .title) private var unit: CGFloat = 1
    private var scaled: CGFloat { size * unit }
    private var written: AttributedString {
        if m.isShown || m.isDone { return AttributedString(p.line.ne) }
        guard m.isBuilding else { return AttributedString(" ") }
        var a = AttributedString(p.lead.map { $0 + " " } ?? ""); a.foregroundColor = Color.cream.opacity(0.62)
        return a + AttributedString(m.used.map { m.order[$0][0] }.joined(separator: p.item?.level == .word ? "" : " ") + " ")
    }

    @ViewBuilder private var feedback: some View {
        if let t = m.trouble, !m.isBusy {
            let words = switch t { case .unheard: "I didn't catch that. Once more?"; case .wrongTile: "Not that one."; case .other(let o): o.map { "That sounded like “\($0)”." } ?? "Not quite. Listen once more and try again." }
            HStack { Text(words); if let i = m.instead { Button("That's what I meant") { play.meant(i, m) }.underline() } }.font(.subheadline).fixedSize(horizontal: false, vertical: true)
        } else if p.isNew, m.isShown, !m.isDone, !p.newPieces.isEmpty {
            TileRows(gap: 14) { ForEach(p.newPieces, id: \.self) { w in Button { Task { await Player.shared.say(w[0], slowly: true) } } label: { HStack(alignment: .firstTextBaseline, spacing: 6) { Text(w[0]).font(.nepali(19, relativeTo: .body)); Text(w[1]).font(.footnote).opacity(0.85) }.frame(minHeight: 34) } } }
        } else if p.isNew, m.isShown, !m.isDone, let n = p.note, !(short && !p.hint.isEmpty) { Text(n.mixed(nepali: 17)).font(.subheadline).opacity(0.92).fixedSize(horizontal: false, vertical: true) }
        else { Text(" ").font(.subheadline).accessibilityHidden(true) }
    }

    @ViewBuilder private var controls: some View {
        VStack(spacing: 6) {
            if !m.isBuilding {
                Button { live ? play.ears.stop() : play.listen(m) } label: { if live { Text("Listening") } else if play.ears.state == .thinking { Text("One moment") } else { Label("Say it", systemImage: "mic.fill") } }.buttonStyle(BigButton(quiet: live))
            } else if m.isShown, p.isNew { Button("Now you") { m.isShown = false }.buttonStyle(BigButton()) }
            else if m.isSyllables {
                let c = m.order.count > 5 ? (m.order.count + 1) / 2 : m.order.count
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: c), spacing: 8) { tiles }
            } else { TileRows { tiles } }
            HStack {
                Button { play.hear(m) } label: { Label("Hear it", systemImage: "speaker.wave.2") }
                Spacer()
                if play.ears.state != .off { Button { m.isBuilding.toggle(); play.prefersBuilding = m.isBuilding } label: { if m.isBuilding { Label("Say it instead", systemImage: "mic") } else { Text("Build it instead") } } }
            }.font(.callout).frame(minHeight: 44).opacity(0.92)
        }
    }
    private var tiles: some View {
        ForEach(m.order.indices, id: \.self) { i in
            Button { withAnimation(.snappy(duration: 0.22)) { play.place(i, m) } } label: {
                VStack(spacing: 0) { Text(m.order[i][0]).font(.nepali(short ? 22 : 26)).lineLimit(1).minimumScaleFactor(0.6); Text(m.order[i][1]).font(.footnote).opacity(0.85).lineLimit(1).minimumScaleFactor(0.7) }
                    .padding(.horizontal, 6).frame(maxWidth: .infinity, minHeight: short ? 52 : 60).background(.white.opacity(0.13), in: .rect(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.white.opacity(0.2)))
            }.buttonStyle(.plain).opacity(m.used.contains(i) ? 0.22 : 1).disabled(m.used.contains(i)).accessibilityLabel("\(m.order[i][0]), \(m.order[i][1])")
        }
    }
}
