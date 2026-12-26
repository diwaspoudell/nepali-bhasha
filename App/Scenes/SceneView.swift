import NepaliCore
import SwiftUI

/// A scene: the picture fills the screen, and only what's needed right now stands at the bottom.
struct SceneView: View {
    let playing: Playing
    let leave: () -> Void
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var low = CGFloat.zero

    var body: some View {
        GeometryReader { g in
            let short = g.size.height < 640
            ZStack(alignment: .bottom) {
                // the face makes room when there's much to read
                FilmView(reel: playing.reel).offset(y: !playing.isAway && low > g.size.height * 0.45 ? -g.size.height * 0.12 : 0).animation(still ? nil : .easeInOut(duration: 0.9), value: low)
                    .overlay { Color.black.opacity(playing.isAway ? 0.42 : 0).animation(.easeInOut(duration: 0.9), value: playing.isAway) }.ignoresSafeArea().accessibilityHidden(true)
                if playing.panel == .camera { Showing(finding: playing.finding).ignoresSafeArea().transition(.comes) }
                VStack {
                    HStack {
                        Button(action: leave) { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 44, height: 44).background(.ultraThinMaterial, in: .circle) }.accessibilityLabel("Leave")
                        Spacer(minLength: 8)
                        if playing.isTheirTurn { Button(playing.isMuted ? "Answering silently" : "I can't talk now") { playing.toggleMute() }.buttonStyle(Pill(isOn: playing.isMuted)).accessibilityAddTraits(playing.isMuted ? .isSelected : []) }
                    }.frame(minHeight: 44).padding(.horizontal, 14).padding(.top, g.safeAreaInsets.top < 20 ? 14 : 0) // an iPhone with a home button has nothing up there that keeps a distance
                    Spacer(minLength: 0)
                }
                // the question about a relative always scrolls: it keeps what was tapped and typed, also when the keyboard takes half the screen
                Group { if case .who = playing.panel { scrolling(short) } else { ViewThatFits(in: .vertical) { Low(playing: playing, short: short); scrolling(short) } } }
                    .frame(maxHeight: g.size.height * 0.86, alignment: .bottom)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { low = $0 }
                    .background(alignment: .bottom) { Shade() }
            }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).statusBarHidden().background(Color("Night"))
        .onChange(of: phase) { _, p in if p == .background { playing.rest() } else if p == .active { playing.comeBack() } }
    }
    private func scrolling(_ short: Bool) -> some View { ScrollView { Low(playing: playing, short: short) }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }
}

extension AnyTransition {
    /// What's new fades in where it belongs, and what's over is gone at once. Nothing slides, so two texts never lie on top of each other.
    static var comes: AnyTransition { .asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.3)), removal: .identity) }
}

/// Darker exactly as far up as there's something to read.
struct Shade: View {
    var body: some View {
        let n = Color("Night"); LinearGradient(stops: [.init(color: n.opacity(0), location: 0), .init(color: n.opacity(0.66), location: 0.3), .init(color: n.opacity(0.93), location: 0.62)], startPoint: .top, endPoint: .bottom).padding(.top, -76).ignoresSafeArea()
    }
}
private struct Pill: ButtonStyle {
    var isOn: Bool
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.subheadline.weight(.semibold)).padding(.horizontal, 16).frame(minHeight: 44).foregroundStyle(isOn ? Color(hex: 0x1A0E10) : Color.cream)
            .background(isOn ? AnyShapeStyle(Color.cream) : AnyShapeStyle(.ultraThinMaterial), in: .capsule).opacity(c.isPressed ? 0.7 : 1).contentShape(.capsule)
    }
}
/// What the camera sees, and the word for it once it has found something.
private struct Showing: View {
    let finding: Finding
    var body: some View {
        ZStack {
            Color("Night")
            if finding.camera.state == .running { CameraPreview(camera: finding.camera).accessibilityLabel("Camera") }
            if let s = finding.found { VStack(spacing: 0) { Text(s.ne).font(.nepali(44)); Text(s.ro).font(.callout) }.shadow(color: .black, radius: 9).transition(.opacity).accessibilityElement(children: .combine) }
        }
    }
}

private struct Low: View {
    let playing: Playing, short: Bool
    private var p: Page { playing.page }

    var body: some View {
        VStack(alignment: .leading, spacing: short ? 9 : 12) {
            if let l = p.theirs {
                VStack(alignment: .leading, spacing: 0) {
                    Text(l.ne).font(.nepali(short ? 28 : 33)).fixedSize(horizontal: false, vertical: true); Text(l.ro).font(.callout).opacity(0.92)
                    if p.isMeant { Text(l.en).font(.callout).opacity(0.92) }
                }.accessibilityElement(children: .combine).id(l.ne).transition(.comes)
            }
            if !p.title.isEmpty { Text(p.title).font(p.theirs == nil ? (short ? .title.weight(.bold) : .largeTitle.weight(.bold)) : .title2.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader).id(p.title).transition(.comes) }
            if !p.cue.isEmpty { Text(p.cue.mixed(nepali: 25)).font(.title3.weight(.semibold)).fixedSize(horizontal: false, vertical: true).id(p.cue).transition(.comes) }
            if !p.text.isEmpty { Text(p.text.mixed(nepali: 19)).opacity(0.9).fixedSize(horizontal: false, vertical: true).id(p.text).transition(.comes) }
            panel.transition(.comes)
            if !p.note.isEmpty { note(p.note) }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 12)
    }

    @ViewBuilder private var panel: some View {
        switch playing.panel {
        case .none: EmptyView()
        case .choose(let o):
            let chips = o.filter { $0.style == .chip }
            if !chips.isEmpty { Flow(spacing: 9) { ForEach(chips) { x in Button(x.label) { playing.press(x.id) }.buttonStyle(Chip()) } } }
            VStack(spacing: 4) { ForEach(o.filter { $0.style != .chip }) { x in if x.style == .big { Button(x.label) { playing.press(x.id) }.buttonStyle(BigButton()) } else { link(x.label, x.id) } } }
        case .say(let m):
            whisper(m); Button { playing.press("go") } label: { Label("Answer", systemImage: "mic.fill") }.buttonStyle(BigButton())
            if let t = m.out { link(t, "out") }; note(m.tip == nil ? "Your voice stays on this iPhone." : "Your own words are fine too. Your voice stays on this iPhone.")
        case .listening(let m):
            whisper(m); HangingLine(level: playing.ears.level)
            if let t = m.out { link(t, "out") } else { note(playing.stand != nil || playing.ears.state == .listening ? (m.tip == nil ? "Listening" : "Listening. Your own words are fine too.") : "One moment") }
        case .build(let m): whisper(m); building(m)
        case .who(let w): Who(they: w.they, short: short) { playing.met($0) }
        case .camera:
            if case .unavailable(let why) = playing.finding.camera.state { Text(why).opacity(0.9) }
            if playing.finding.found == nil { link("Use the tea on the table instead", "none") }
        }
    }
    private func link(_ t: String, _ id: String) -> some View { Button(t) { playing.press(id) }.font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect) }
    private func note(_ s: String) -> some View { Text(s).font(.footnote).opacity(0.85).multilineTextAlignment(.center).frame(maxWidth: .infinity) }
    /// The line, as if the person beside them whispered it.
    @ViewBuilder private func whisper(_ m: Moment) -> some View {
        if let t = m.tip {
            Button { playing.whisper(m) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) { Text(t.ne).font(.nepali(25)); Text("\(t.ro) · \(t.en)").font(.footnote).opacity(0.92) }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0); Image(systemName: "speaker.wave.2")
                }.padding(.horizontal, 16).padding(.vertical, 8).background(.ultraThinMaterial, in: .rect(cornerRadius: 18)).contentShape(.rect)
            }.buttonStyle(.plain).accessibilityLabel("\(t.ro), \(t.en)").accessibilityHint("Hear it slowly")
        }
    }
    /// The answer stands above the line, with room between them.
    @ViewBuilder private func building(_ m: Moment) -> some View {
        let words = playing.put.map { m.tiles[$0][0] }.joined(separator: " ")
        VStack(spacing: 0) {
            Text(words.isEmpty ? " " : words).font(.nepali(short ? 27 : 32)).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect).onTapGesture { playing.takeBack() }
                .accessibilityLabel(words.isEmpty ? "Your answer, still empty" : words).accessibilityHint("Takes the last word back").accessibilityAddTraits(.isButton)
            HangingLine().padding(.vertical, -4)
        }
        TileRows { ForEach(m.tiles.indices, id: \.self) { i in
            Button { withAnimation(.snappy(duration: 0.2)) { playing.place(i) } } label: {
                VStack(spacing: 0) { Text(m.tiles[i][0]).font(.nepali(23)).lineLimit(1).minimumScaleFactor(0.6); Text(m.tiles[i][1]).font(.footnote).opacity(0.9).lineLimit(1).minimumScaleFactor(0.7) }
                    .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: short ? 50 : 56).background(Color.cream.opacity(0.15), in: .rect(cornerRadius: 15)).contentShape(.rect)
            }.buttonStyle(.plain).disabled(playing.put.contains(i)).opacity(playing.put.contains(i) ? 0.3 : 1).accessibilityLabel("\(m.tiles[i][0]), \(m.tiles[i][1])")
        } }.dynamicTypeSize(...DynamicTypeSize.accessibility1)
        if !words.isEmpty { HStack { Button("Undo") { playing.takeBack() }.font(.body.weight(.semibold)).frame(minWidth: 60, minHeight: 44); Spacer(); Button("Say it silently") { playing.press("sent") }.font(.body.weight(.bold)).frame(minHeight: 44) }.contentShape(.rect) }
        else if let t = m.out { link(t, "out") }
    }
}

/// Who somebody in a scene is in the learner's own family, and what they call them. Never assumed.
struct Who: View {
    let they: String; var short = false
    let done: (Relation) -> Void
    @State private var who: Relative?
    private let c = Course.shared

    var body: some View {
        if let who {
            VStack(alignment: .leading, spacing: 8) { NamePicker(question: c.asking(who), short: short) { done(Relation(who: who.id, word: $0)) }; Button("Someone else after all") { self.who = nil }.font(.callout).frame(minHeight: 44) }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("Who is \(they) in your family?").font(.title2.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Flow(spacing: 9) {
                    ForEach(c.elders(they: they)) { r in Button(r.mine) { who = r }.buttonStyle(Chip()) }
                    Button("Someone else, or not sure") { done(Relation(who: "nobody")) }.buttonStyle(Chip(quiet: true))
                }
                Text("You can change it later. It stays on this iPhone.").font(.footnote).opacity(0.85)
            }
        }
    }
}
extension Relative { /// "Your grandmother", as the learner says it.
    var mine: String { label.hasPrefix("your ") ? "My " + label.dropFirst(5) : label.prefix(1).uppercased() + label.dropFirst() } }
