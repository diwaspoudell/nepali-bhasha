import SwiftUI

struct LessonView: View {
    @Environment(AppModel.self) private var app
    @State private var rounds: [Round] = []
    @State private var at = 0
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RoundIcon(name: "xmark", label: "Leave lesson") { app.cover = nil }
                Climb(count: rounds.count, at: at).frame(height: 40).padding(.trailing, 16)
            }.padding(.horizontal, 16).padding(.vertical, 8)
            if rounds.indices.contains(at) {
                Group {
                    switch rounds[at] {
                    case .letters: LettersRound(next: next)
                    case .order: OrderRound(next: next)
                    case .isWords: IsWordsRound(next: next)
                    case .dial: DialRound(next: next)
                    case .say: SayRound(next: next)
                    }
                }.id(at).transition(.push(from: .trailing))
            }
        }.background(Color.ground).onAppear { if rounds.isEmpty { rounds = app.rounds; at = min(Launch.round, rounds.count - 1) } }
    }
    private func next() { if at + 1 < rounds.count { withAnimation(.smooth) { at += 1 } } else { app.cover = nil; Task { try? await Task.sleep(for: .milliseconds(450)); app.cover = .talk } } }
}

struct Climb: View {
    let count: Int, at: Int
    var body: some View {
        GeometryReader { g in
            let n = CGFloat(max(1, count)), p = { (i: Int) in CGPoint(x: 8 + CGFloat(i) * (g.size.width - 34) / n, y: 36 - CGFloat(i) * 22 / n - (i % 2 == 1 ? 4 : 0)) }
            let line = { (to: Int) in Path { q in q.addLines((0...to).map(p)) } }
            line(max(1, count)).stroke(Color.rule, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            line(at).stroke(Color.lake, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            Pennant().frame(width: 20, height: 26).position(x: p(at).x + 9, y: p(at).y - 13)
        }.accessibilityElement().accessibilityLabel("Round \(at + 1) of \(count)")
    }
}
/// Nepal's flag shape marks where you are.
struct Pennant: View {
    var body: some View {
        Canvas { c, z in
            let k = z.height / 40
            let f = Path { p in p.addLines([(1, 1), (28, 16), (11, 16), (30, 34), (1, 34)].map { CGPoint(x: $0.0 * k, y: $0.1 * k) }); p.closeSubpath() }
            c.stroke(Path { $0.move(to: CGPoint(x: 1, y: 0)); $0.addLine(to: CGPoint(x: 1, y: z.height)) }, with: .color(.brown), lineWidth: 2)
            c.fill(f, with: .color(.crimson)); c.stroke(f, with: .color(Color(red: 0.07, green: 0.22, blue: 0.56)), lineWidth: 1.8)
        }
    }
}

struct RoundPage<Content: View, Foot: View>: View {
    @ViewBuilder let content: Content; @ViewBuilder let foot: Foot
    var body: some View { VStack(spacing: 0) { ScrollView { VStack(alignment: .leading, spacing: 14) { content }.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20).padding(.top, 10).padding(.bottom, 20) }; foot }.foregroundStyle(Color.ink) }
}
struct Title: View { let t: String; init(_ t: String) { self.t = t }; var body: some View { Text(t).font(.anek(27, .heavy, relativeTo: .title)).fixedSize(horizontal: false, vertical: true) } }
struct Sub: View { let t: String; init(_ t: String) { self.t = t }; var body: some View { Text(t).font(.anek(17)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true) } }

private struct LettersRound: View {
    let next: () -> Void
    private let l = Course.shared.letters
    @State private var tiles = (Course.shared.letters.pieces + Course.shared.letters.decoys).shuffled()
    @State private var picked: [Int] = []
    private var word: [Course.Answer] { picked.map { tiles[$0] } }
    private var full: Bool { picked.count == l.pieces.count }
    var body: some View {
        RoundPage {
            Title("Read your first word")
            Sub("Two pieces make the word for \(l.word.en). Find “\(l.pieces[0].ro ?? "")”, then “\(l.pieces[1].ro ?? "")”.")
            Text(word.isEmpty ? "·" : word.map(\.text).joined()).font(.anek(92, .bold, relativeTo: .largeTitle)).frame(maxWidth: .infinity, minHeight: 130)
            HStack(spacing: 12) { ForEach(tiles.indices, id: \.self) { i in Button { picked.append(i) } label: { VStack(spacing: 0) { Text(tiles[i].text).font(.anek(36, .bold)); Text(full ? tiles[i].ro ?? "" : "?").font(.anek(15)).foregroundStyle(Color.soft) }.frame(minWidth: 60) }.buttonStyle(TileStyle()).disabled(picked.contains(i) || full) } }.frame(maxWidth: .infinity)
        } foot: {
            if full {
                if word == l.pieces { Feedback(good: true, title: "\(l.word.ne), \(l.word.ro): \(l.word.en)", text: l.tip, next: next) }
                else { Feedback(good: false, title: "That says “\(word.compactMap(\.ro).joined())”", text: l.pieces.map { "\($0.text) is “\($0.ro ?? "")”." }.joined(separator: " "), button: "Try again") { picked = [] } }
            }
        }.animation(.snappy, value: picked)
    }
}

private struct OrderRound: View {
    let next: () -> Void
    private let o = Course.shared.order
    @State private var tiles = Course.shared.order.tiles.shuffled()
    @State private var picked: [Int] = []
    var body: some View {
        let full = picked.count == tiles.count
        RoundPage { Title("“\(o.say)”"); Sub("Put it in Nepali order."); OrderTiles(tiles: tiles, picked: $picked, locked: full).padding(.top, 8) } foot: {
            if full {
                if picked.map({ tiles[$0] }) == o.tiles { Feedback(good: true, title: "That's how you'd say it", text: o.tip, next: next) }
                else { Feedback(good: false, title: "Not quite", text: "Start with how many, then what, and leave the verb for the end.", button: "Try again") { picked = [] } }
            }
        }.animation(.snappy, value: full)
    }
}

private struct IsWordsRound: View {
    let next: () -> Void
    @State private var i = 0
    @State private var pick: String?
    var body: some View {
        let w = Course.shared.isWords[i]
        RoundPage {
            Title("Two words for “is”")
            Sub(Course.shared.notes.first { $0.id == "is" }?.text ?? "")
            (Text(w.ne + " ") + Text(pick == nil ? "＿" : w.answer == "ho" ? "हो" : "छ").foregroundStyle(pick == nil ? Color.rule : .good)).font(.anek(38, .bold, relativeTo: .title)).padding(.top, 14)
            Sub("\(w.ro) … · \(w.en)")
            HStack(spacing: 12) {
                ForEach([("ho", "हो"), ("chha", "छ")], id: \.0) { o in
                    Button { pick = o.0 } label: { VStack(spacing: 0) { Text(o.1).font(.anek(32, .bold)); Text(o.0).font(.anek(16)).foregroundStyle(Color.soft) }.frame(maxWidth: .infinity, minHeight: 82) }
                        .buttonStyle(OptionStyle(mark: pick == nil ? .plain : o.0 == w.answer ? .good : pick == o.0 ? .off : .plain)).disabled(pick != nil)
                }
            }.padding(.top, 12)
        } foot: {
            if let pick { Feedback(good: pick == w.answer, title: pick == w.answer ? "Yes" : "Not quite", text: w.answer == "ho" ? "It tells you what it is, or its name, so हो." : "It tells you how it is, so छ.") { self.pick = nil; if i + 1 < Course.shared.isWords.count { i += 1 } else { next() } } }
        }.animation(.snappy, value: pick)
    }
}

private struct DialRound: View {
    let next: () -> Void
    private let d = Course.shared.dial
    @State private var i = 0
    @State private var level = 0
    @State private var ok: Bool?
    var body: some View {
        let p = d.people[i], l = d.levels[level]
        RoundPage {
            HStack(spacing: 14) {
                Image("\(p.id)-\(ok == nil ? "ok" : ok! ? "glad" : "hmm")").resizable().frame(width: 84, height: 84).clipShape(.circle).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) { Title(p.en); Sub("Turn the dial, then offer tea.") }
            }
            NepaliLine(ne: l.ne, ro: l.ro, size: 33).padding(.top, 8)
            Dial(levels: d.levels.map { ($0.pronoun, $0.pronounRo) }, value: $level).disabled(ok != nil)
        } foot: {
            if let ok { Feedback(good: ok, title: ok ? p.right : p.wrong, button: ok ? "Continue" : "Try again") { self.ok = nil; if ok { level = 0; if i + 1 < d.people.count { i += 1 } else { next() } } } }
            else { Button("Offer the tea") { ok = level == p.answer }.buttonStyle(.big).padding(.horizontal, 20).padding(.bottom, 14) }
        }.animation(.snappy, value: ok)
    }
}

/// Turn it like a volume knob. Each stop is a level of respect, and you feel it click.
struct Dial: View {
    let levels: [(String, String)]; @Binding var value: Int
    var body: some View {
        GeometryReader { g in
            let c = CGPoint(x: g.size.width / 2, y: 146), r: CGFloat = 92, angle = Double(value - 1) * 62
            ZStack {
                Path { $0.addArc(center: c, radius: r, startAngle: .degrees(-152), endAngle: .degrees(-28), clockwise: false) }.stroke(Color.rule, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                ZStack { Capsule().fill(Color.ink).frame(width: 6, height: 74).offset(y: -44); Circle().fill(Color.ink).frame(width: 18).offset(y: -82); Circle().fill(Color.crimson).frame(width: 78); Circle().fill(Color(red: 0.94, green: 0.26, blue: 0.35)).frame(width: 60) }.rotationEffect(.degrees(angle)).position(c)
                ForEach(levels.indices, id: \.self) { i in
                    Button { value = i } label: { VStack(spacing: 0) { Text(levels[i].0).font(.anek(21, .bold)); Text(levels[i].1).font(.anek(14)).foregroundStyle(Color.soft) }.foregroundStyle(i == value ? Color.accentColor : .ink).frame(minWidth: 64, minHeight: 48) }
                        .buttonStyle(.plain).position(x: [c.x - 138, c.x, c.x + 138][i], y: [104, 22, 104][i]).accessibilityAddTraits(i == value ? .isSelected : [])
                }
            }.contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 6).onChanged { v in let a = atan2(v.location.x - c.x, c.y - v.location.y) * 180 / .pi; value = a < -31 ? 0 : a > 31 ? 2 : 1 })
        }.frame(height: 190).animation(.spring(duration: 0.3, bounce: 0.4), value: value).sensoryFeedback(.selection, trigger: value)
    }
}

/// You next to the iPhone's Nepali voice: length and rhythm only.
private struct SayRound: View {
    let next: () -> Void
    private let o = Course.shared.order
    @State private var ear = Listener()
    @State private var voice: SoundShape?
    @State private var you: SoundShape?
    @GestureState private var down = false
    var body: some View {
        RoundPage {
            Title("Say it out loud")
            NepaliLine(ne: o.ne, ro: o.ro).padding(.vertical, 10)
            if let you {
                if let voice { Sub("The voice"); Bars(shape: voice, color: .lake) }
                Sub("You"); Bars(shape: you, color: .good)
                Sub("This compares length and rhythm. It can't tell whether each sound is right, so trust your ear too.")
            } else {
                Image(systemName: "mic.fill").font(.system(size: 42)).foregroundStyle(.white).frame(width: 112, height: 112).background(down ? Color.crimsonDeep : .crimson, in: .circle)
                    .scaleEffect(ear.state == .listening ? 1 + CGFloat(min(0.25, ear.level * 2)) : 1).animation(.easeOut(duration: 0.1), value: ear.level).frame(maxWidth: .infinity).padding(.top, 24)
                    .gesture(DragGesture(minimumDistance: 0).updating($down) { _, s, _ in s = true })
                    .accessibilityElement().accessibilityLabel("Record").accessibilityAddTraits(.isButton).accessibilityAction { toggle() }
                Group { if case .denied(let why) = ear.state { Text(why) } else { Text(ear.state == .listening ? "Listening…" : "Hold and say it") } }.font(.anek(17, .semibold)).frame(maxWidth: .infinity).multilineTextAlignment(.center)
            }
        } foot: {
            if let you {
                if let voice { let r = SoundShape.compare(you: you, voice: voice); Feedback(good: r.close, title: r.close ? "That flows" : "Have another go", text: r.text, button: "Go to the tea stall", next: next); }
                else { Feedback(good: true, title: "Recorded", text: "This iPhone has no Nepali voice to compare with yet.", button: "Go to the tea stall", next: next) }
                Button("Say it again") { self.you = nil }.buttonStyle(.quiet).background(Color.ground)
            } else { Button("I can't speak out loud now", action: next).buttonStyle(.quiet).padding(.bottom, 14) }
        }
        .task { voice = await Voice.shared.shape(of: o.ne) }
        .onChange(of: down) { _, d in Task { if d { await ear.start(english: false) } else if ear.state == .listening { you = await ear.stop() } } }
    }
    private func toggle() { Task { if ear.state == .listening { you = await ear.stop() } else { await ear.start(english: false) } } }
}
struct Bars: View { let shape: SoundShape, color: Color; var body: some View { HStack(spacing: 3) { ForEach(Array(shape.bars(40).enumerated()), id: \.offset) { Capsule().fill(color).frame(height: max(4, 52 * $0.element)) } }.frame(height: 54).accessibilityHidden(true) } }
