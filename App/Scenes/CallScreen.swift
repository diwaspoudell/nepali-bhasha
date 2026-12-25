import NepaliCore
import SwiftUI

/// The call: the picture fills the screen, and only what's needed right now stands at the bottom.
struct CallScreen: View {
    let call: Calling
    /// Nil on the very first call, where there's nowhere to go back to yet.
    var leave: (() -> Void)?
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var low = CGFloat.zero

    var body: some View {
        GeometryReader { g in
            let short = g.size.height < 640
            ZStack(alignment: .bottom) {
                // the face makes room when there's much to read
                FilmView(reel: call.reel).offset(y: !call.isAway && low > g.size.height * 0.45 ? -g.size.height * 0.12 : 0).animation(still ? nil : .easeInOut(duration: 0.9), value: low)
                    .overlay { Color.black.opacity(call.isAway ? 0.38 : 0).animation(.easeInOut(duration: 0.9), value: call.isAway) }.ignoresSafeArea().accessibilityHidden(true)
                if call.isRinging { Glow().ignoresSafeArea().accessibilityHidden(true) }
                VStack(spacing: 0) {
                    HStack {
                        if let leave { Button(action: leave) { Image(systemName: "xmark").font(.body.weight(.semibold)).frame(width: 44, height: 44) }.accessibilityLabel("Leave") }
                        Spacer(minLength: 8)
                        if call.isHeld { Button(call.isMuted ? "You're on mute" : "I can't talk now") { call.toggleMute() }.buttonStyle(Pill(isOn: call.isMuted)).accessibilityAddTraits(call.isMuted ? .isSelected : []) }
                    }.frame(minHeight: 44).padding(.horizontal, 14)
                    Overheard(call: call).padding(.top, g.size.height * (short ? 0.05 : 0.09)).padding(.horizontal, 22)
                    Spacer(minLength: 0)
                }
                ViewThatFits(in: .vertical) { Low(call: call, short: short); ScrollView { Low(call: call, short: short) }.scrollBounceBehavior(.basedOnSize).defaultScrollAnchor(.bottom) }
                    .frame(maxHeight: g.size.height * 0.86, alignment: .bottom)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { low = $0 }
                    .background(alignment: .bottom) {
                        let n = Color("Night"); LinearGradient(stops: [.init(color: n.opacity(0), location: 0), .init(color: n.opacity(0.66), location: 0.3), .init(color: n.opacity(0.93), location: 0.62)], startPoint: .top, endPoint: .bottom).padding(.top, -76).ignoresSafeArea()
                    }
            }
        }
        .foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).statusBarHidden().background(Color("Night"))
        .onChange(of: phase) { _, p in if p == .background { call.ears.stop() } }
    }
}

/// The phone on the table lights up while it rings.
private struct Glow: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var isOn = false
    var body: some View {
        RadialGradient(colors: [Color(hex: 0xBED7FF).opacity(0.36), .clear], center: UnitPoint(x: 0.47, y: 0.47), startRadius: 0, endRadius: 190).opacity(isOn ? 1 : 0.6)
            .onAppear { if still { isOn = true } else { withAnimation(.easeInOut(duration: 0.75).repeatForever()) { isOn = true } } }
    }
}

private struct Pill: ButtonStyle {
    var isOn: Bool
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.subheadline.weight(.semibold)).padding(.horizontal, 16).frame(minHeight: 44).foregroundStyle(isOn ? Color(hex: 0x1A0E10) : Color.cream)
            .background(isOn ? AnyShapeStyle(Color.cream) : AnyShapeStyle(.ultraThinMaterial), in: .capsule).opacity(c.isPressed ? 0.7 : 1).contentShape(.capsule)
    }
}

/// What comes out of the phone on the table: words they know light up, the rest is only its shape.
private struct Overheard: View {
    let call: Calling
    var body: some View {
        VStack(spacing: 12) {
            ForEach(Array(call.over.enumerated()), id: \.offset) { i, words in
                let isNow = i == call.over.count - 1
                HStack(alignment: .center, spacing: 9) {
                    ForEach(Array(words.enumerated()), id: \.offset) { j, w in
                        Group {
                            if w.isKnown { VStack(spacing: 0) { Text(w.ne).font(.nepali(30)); Text(w.ro).font(.footnote.weight(.medium)) }.shadow(color: .black.opacity(0.7), radius: 7) }
                            else { Capsule().fill(Color.cream.opacity(0.42)).frame(width: CGFloat(w.ne.unicodeScalars.count) * 11, height: 9).accessibilityHidden(true) }
                        }.opacity(!isNow || j < call.lit ? 1 : 0)
                    }
                }.frame(minHeight: 44).opacity(isNow ? 1 : 0.35)
            }
        }.dynamicTypeSize(...DynamicTypeSize.xxxLarge).frame(maxWidth: .infinity).accessibilityElement(children: .combine)
    }
}

private struct Low: View {
    let call: Calling, short: Bool
    @Environment(\.dynamicTypeSize) private var type
    private var t: CallText { call.text }

    var body: some View {
        VStack(alignment: .leading, spacing: short ? 9 : 12) {
            if !t.small.isEmpty { Text(t.small).font(.callout).opacity(0.9) }
            if let l = t.theirs {
                VStack(alignment: .leading, spacing: 0) {
                    Text(l.ne).font(.nepali(short ? 28 : 33)).fixedSize(horizontal: false, vertical: true); Text(l.ro).font(.callout).opacity(0.92)
                    if t.isTranslated { Text(l.en).font(.callout).opacity(0.92) }
                }.accessibilityElement(children: .combine)
            }
            if !t.title.isEmpty { Text(t.title.mixed(nepali: short ? 31 : 36)).font(isLarge ? (short ? .title.weight(.bold) : .largeTitle.weight(.bold)) : .title2.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader) }
            if !t.text.isEmpty { Text(t.text.mixed(nepali: 19)).opacity(0.9).fixedSize(horizontal: false, vertical: true) }
            panel
            if !t.note.isEmpty { Text(t.note).font(.footnote).opacity(0.82).multilineTextAlignment(.center).frame(maxWidth: .infinity) }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.bottom, 12)
    }
    private var isLarge: Bool { t.theirs == nil && call.isAway }

    @ViewBuilder private var panel: some View {
        switch call.panel {
        case .none: EmptyView()
        case .choose(let o):
            if o.contains(where: { $0.style == .chip }) { Flow(spacing: 9) { ForEach(o) { x in Button(x.label) { call.press(x.id) }.buttonStyle(Chip()) } } }
            else { VStack(spacing: 4) { ForEach(o) { x in if x.style == .big { Button(x.label) { call.press(x.id) }.buttonStyle(BigButton()) } else { Button(x.label) { call.press(x.id) }.font(.body.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect) } } } }
        case .say(let y): whisper(y); Button { call.press("go") } label: { Label(y.isHeld ? "I'm here" : "Say it", systemImage: "mic.fill") }.buttonStyle(BigButton()); if !y.isHeld { note("Your voice stays on this iPhone.") }
        case .listening(let y): whisper(y); HangingLine(level: call.ears.level); note(call.stand != nil || call.ears.state == .listening ? "Listening" : "One moment")
        case .build(let y): whisper(y); building(y)
        case .meet: Meeting(short: short) { call.met($0, $1) }
        }
    }
    private func note(_ s: String) -> some View { Text(s).font(.footnote).opacity(0.85).multilineTextAlignment(.center).frame(maxWidth: .infinity) }
    /// The line, as if the person beside them whispered it.
    @ViewBuilder private func whisper(_ y: YourTurn) -> some View {
        if y.isWhispered {
            Button { call.whisper(y) } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) { Text(y.line.ne).font(.nepali(25)); Text("\(y.line.ro) · \(y.line.en)").font(.footnote).opacity(0.92) }.multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0); Image(systemName: "speaker.wave.2")
                }.padding(.horizontal, 16).padding(.vertical, 8).background(.ultraThinMaterial, in: .rect(cornerRadius: 18)).contentShape(.rect)
            }.buttonStyle(.plain).accessibilityLabel("\(y.line.ne), \(y.line.en)").accessibilityHint("Hear it slowly")
        }
    }
    /// The answer stands above the line, with room between them.
    @ViewBuilder private func building(_ y: YourTurn) -> some View {
        VStack(spacing: 0) {
            Text(call.put.isEmpty ? " " : call.put.map { y.tiles[$0][0] }.joined(separator: " ")).font(.nepali(short ? 27 : 32)).frame(maxWidth: .infinity, minHeight: 44).contentShape(.rect).onTapGesture { call.takeBack() }
                .accessibilityLabel(call.put.isEmpty ? "Your answer, still empty" : call.put.map { y.tiles[$0][0] }.joined(separator: " ")).accessibilityHint("Takes the last word back").accessibilityAddTraits(.isButton)
            HangingLine().padding(.vertical, -4)
        }
        TileRows { ForEach(y.tiles.indices, id: \.self) { i in
            Button { withAnimation(.snappy(duration: 0.2)) { call.place(i) } } label: {
                VStack(spacing: 0) { Text(y.tiles[i][0]).font(.nepali(23)).lineLimit(1).minimumScaleFactor(0.6); Text(y.tiles[i][1]).font(.footnote).opacity(0.9).lineLimit(1).minimumScaleFactor(0.7) }
                    .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: short ? 50 : 56).background(Color.cream.opacity(0.15), in: .rect(cornerRadius: 15)).contentShape(.rect)
            }.buttonStyle(.plain).disabled(call.put.contains(i)).opacity(call.put.contains(i) ? 0.3 : 1).accessibilityLabel("\(y.tiles[i][0]), \(y.tiles[i][1])")
        } }.dynamicTypeSize(...DynamicTypeSize.accessibility1)
        if call.put.isEmpty { note("You're on mute. Put your answer together, and they'll hear it.").frame(minHeight: short ? 34 : 54) } else { Button("Send it, silently") { call.press("sent") }.buttonStyle(BigButton()) }
    }
}

/// Who they'd like on the call, and what they call them. Asked after the first call, never assumed.
struct Meeting: View {
    var short = false
    let done: (_ who: String?, _ word: String) -> Void
    @State private var who: String?
    @State private var isPicked = false
    @State private var isAll = false
    private let c = Course.shared
    private static let first = ["partner's mother", "partner's father", "my mother", "my father", "grandmother", "grandfather", "aunt", "uncle"], more = ["older sibling or cousin", "sibling or cousin my age", "partner", "friend", "child"]

    var body: some View {
        if isPicked {
            VStack(alignment: .leading, spacing: 8) {
                if who == "child" { Text("Everyone learns the polite way first, so an older relative takes the first calls.").font(.callout).opacity(0.9) }
                NamePicker(question: question, short: short) { done(who, $0) }
                Button("Someone else after all") { isPicked = false; who = nil }.font(.callout).frame(minHeight: 44)
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("Who would you like to be on this call with?").font(.title2.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                Flow(spacing: 9) {
                    ForEach(isAll ? Self.more : Self.first, id: \.self) { id in Button(name(id)) { who = id; isPicked = true }.buttonStyle(Chip()) }
                    Button(isAll ? "Back" : "Someone else") { isAll.toggle() }.buttonStyle(Chip(quiet: true))
                    Button("Not sure yet") { isPicked = true }.buttonStyle(Chip(quiet: true))
                }
                Text("You can change it later. It stays on this iPhone.").font(.footnote).opacity(0.85)
            }
        }
    }
    private var question: Asking { var w = Wish(); if let who { w.pick(who, in: .people) }; return c.asking(w) }
    private func name(_ id: String) -> String { let l = c.relative(id).label; return (l.hasPrefix("your ") ? "My " + l.dropFirst(5) : l.prefix(1).uppercased() + l.dropFirst()) }
}
