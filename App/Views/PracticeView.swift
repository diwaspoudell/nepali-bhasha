import SwiftUI

struct PracticeView: View {
    @Environment(AppModel.self) private var app
    @State private var booth = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Practise").font(.anek(36, .heavy, relativeTo: .largeTitle))
                Sub("Pick up your phone and use the room you're in.").padding(.bottom, 10)
                row("camera.viewfinder", "Word hunt", "Point the camera at things and learn their names") { app.cover = .hunt }
                row("hand.raised.fill", "Hand signs", "Count on your fingers, greet with a namaste") { app.cover = .hands }
                row("hand.draw.fill", "Write a letter", "Trace Devanagari with your finger") { app.cover = .write }
                row("video.fill", "Video diary", "Film a line at each stop and hear yourself change") { app.cover = .diary }
                row("text.bubble.fill", "Say it in English", "Get the Nepali line for what you mean") { app.cover = .help }
                Text("For Nepali speakers").font(.anek(19, .bold)).padding(.top, 26)
                row("waveform.badge.mic", "Recording booth", "Read the lines aloud and flag any that sound wrong") { booth = true }
            }.padding(20).foregroundStyle(Color.ink)
        }.background(Color.ground).fullScreenCover(isPresented: $booth) { BoothView() }
    }
    private func row(_ icon: String, _ t: String, _ s: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Image(systemName: icon).font(.system(size: 23, weight: .semibold)).foregroundStyle(Color.lake).frame(width: 56, height: 56).background(Color.panel, in: .circle)
                    VStack(alignment: .leading, spacing: 0) { Text(t).font(.anek(21, .bold)); Text(s).font(.anek(16)).foregroundStyle(Color.soft) }.multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }.padding(.vertical, 14)
                Divider()
            }.contentShape(.rect)
        }.buttonStyle(.plain)
    }
}

struct WordsView: View {
    @Environment(AppModel.self) private var app
    @State private var open: Course.Word?
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                Text("Your words").font(.anek(36, .heavy, relativeTo: .largeTitle))
                Sub("Three peaks means it's holding. Use a word in a conversation to raise it.")
                ForEach([true, false], id: \.self) { k in
                    Text(k ? "You already had these" : "New").font(.anek(19, .bold)).padding(.top, 22)
                    ForEach(app.course.words.filter { $0.known == k }) { w in
                        Button { open = w } label: {
                            VStack(spacing: 0) { HStack { VStack(alignment: .leading, spacing: 0) { Text(w.ne).font(.anek(23, .bold)); Text("\(w.ro) · \(w.en)").font(.anek(16)).foregroundStyle(Color.soft) }; Spacer(); Peaks(n: app.strength(w)) }.padding(.vertical, 10); Divider() }.contentShape(.rect)
                        }.buttonStyle(.plain)
                    }
                }
            }.padding(20).foregroundStyle(Color.ink)
        }.background(Color.ground)
        .sheet(item: $open) { w in
            VStack(alignment: .leading, spacing: 14) {
                NepaliLine(ne: w.ne, ro: w.ro, size: 52); Text(w.en).font(.anek(27, .heavy))
                if let e = w.example { NepaliLine(ne: e.ne, ro: "\(e.ro) \(e.en)", size: 23) }
            }.padding(24).frame(maxHeight: .infinity, alignment: .top).padding(.top, 10).presentationDetents([.height(320)]).presentationBackground(Color.ground)
        }
    }
}
struct Peaks: View {
    let n: Int
    var body: some View { HStack(alignment: .bottom, spacing: 3) { ForEach(1...3, id: \.self) { i in Path { p in p.addLines([CGPoint(x: 0, y: 7 + 5 * i), CGPoint(x: 7, y: 0), CGPoint(x: 14, y: 7 + 5 * i)]); p.closeSubpath() }.fill(i <= n ? Color.lake : .rule).frame(width: 14, height: CGFloat(7 + 5 * i)) } }.accessibilityElement().accessibilityLabel("\(n) of 3") }
}

struct PeopleView: View {
    @Environment(AppModel.self) private var app
    @State private var note: Course.Person?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Talk to someone").font(.anek(36, .heavy, relativeTo: .largeTitle))
                Sub("Each person speaks with a different level of respect and speed.").padding(.bottom, 10)
                ForEach(app.course.people) { p in
                    Button { p.open ? (app.cover = .talk) : (note = p) } label: {
                        VStack(spacing: 0) {
                            HStack(spacing: 14) {
                                Image("\(p.id)-ok").resizable().frame(width: 64, height: 64).clipShape(.circle).opacity(p.open ? 1 : 0.55).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 0) { Text(p.en).font(.anek(20, .bold)); Text(p.about).font(.anek(16)).foregroundStyle(Color.soft) }.multilineTextAlignment(.leading)
                                Spacer(minLength: 0); Image(systemName: p.open ? "bubble.left.fill" : "lock.fill").foregroundStyle(p.open ? Color.lake : .soft)
                            }.padding(.vertical, 14); Divider()
                        }.contentShape(.rect)
                    }.buttonStyle(.plain)
                }
            }.padding(20).foregroundStyle(Color.ink)
        }.background(Color.ground).alert(note?.en ?? "", isPresented: Binding { note != nil } set: { if !$0 { note = nil } }) { Button("OK") {} } message: { Text("This conversation isn't written yet. Didi is at the tea stall.") }
    }
}

/// Trace a letter; the shape of your strokes is compared with the letter itself.
struct WriteView: View {
    @Environment(AppModel.self) private var app
    @State private var i = 0
    @State private var strokes: [[CGPoint]] = []
    @State private var ok: Bool?
    private let letters = Course.shared.trace
    var body: some View {
        let l = letters[i]
        VStack(spacing: 0) {
            HStack(spacing: 12) { RoundIcon(name: "xmark", label: "Close") { app.cover = nil }; VStack(alignment: .leading, spacing: 0) { Title("Trace the letter"); Sub("\(l.ro), as in \(l.hint)") }; Spacer(); SpeakButton(text: l.ne) }.padding(.horizontal, 16).padding(.vertical, 8)
            GeometryReader { g in
                let s = min(g.size.width, g.size.height), box = CGRect(x: (g.size.width - s) / 2, y: (g.size.height - s) / 2, width: s, height: s)
                ZStack {
                    RoundedRectangle(cornerRadius: 28).fill(Color.panel)
                    LetterImage(letter: l.ne).frame(width: s, height: s)
                    Canvas { c, _ in for st in strokes { var p = Path(); if let f = st.first { p.move(to: at(f, box)); for q in st { p.addLine(to: at(q, box)) } }; c.stroke(p, with: .color(.crimson), style: StrokeStyle(lineWidth: s * 0.085, lineCap: .round, lineJoin: .round)) } }
                }
                .contentShape(.rect).gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    guard ok == nil else { return }
                    let p = CGPoint(x: (v.location.x - box.minX) / s, y: (v.location.y - box.minY) / s)
                    if v.translation == .zero || strokes.isEmpty { strokes.append([p]) } else { strokes[strokes.count - 1].append(p) }
                })
                .accessibilityElement().accessibilityLabel("Trace \(l.ro) here with your finger").accessibilityAddTraits(.allowsDirectInteraction)
            }.padding(16)
            if let ok { Feedback(good: ok, title: ok ? "That's it" : "Close, stay on the shape", text: ok ? "The line on top is drawn last. In a word, the letters hang from it together." : "Cover the whole pale letter.", button: ok ? "Next letter" : "Try again") { strokes = []; self.ok = nil; if ok { i = (i + 1) % letters.count } } }
            else { VStack(spacing: 4) { Button("Check it") { ok = LetterJudge.isGood(l.ne, strokes: strokes) }.buttonStyle(.big).disabled(strokes.isEmpty); Button("Clear") { strokes = [] }.buttonStyle(.quiet) }.padding(.horizontal, 20).padding(.bottom, 8) }
        }.background(Color.ground).foregroundStyle(Color.ink).animation(.snappy, value: ok)
    }
    private func at(_ p: CGPoint, _ b: CGRect) -> CGPoint { CGPoint(x: b.minX + p.x * b.width, y: b.minY + p.y * b.height) }
}
/// Drawn by the same code the judge uses, so what you trace is what is checked.
private struct LetterImage: UIViewRepresentable {
    let letter: String
    final class V: UIView { var letter = ""; override func draw(_ r: CGRect) { LetterJudge.draw(letter, in: bounds, color: UIColor(named: "Letter") ?? .lightGray) } }
    func makeUIView(context: Context) -> V { let v = V(); v.backgroundColor = .clear; v.contentMode = .redraw; v.isAccessibilityElement = false; return v }
    func updateUIView(_ v: V, context: Context) { v.letter = letter; v.setNeedsDisplay() }
}

/// Type or say what you mean in English and get the checked Nepali line, or ask why.
struct HelpView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    var inSheet = false
    @State private var text = ""
    @State private var ear = Listener()
    @State private var found: EnglishHelper.Found?
    @State private var note: Course.Note?
    @State private var nothing = false
    @State private var working = false
    @FocusState private var typing: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { RoundIcon(name: "xmark", label: "Close") { dismiss() }; Spacer() }
            Title("Say it in English")
            Sub(EnglishHelper.hasAppleIntelligence ? "Apple Intelligence works out what you mean and picks the matching line from a list. It never writes Nepali itself." : "The app matches your words to a line from its list, on this iPhone.")
            HStack(spacing: 8) {
                TextField("I'm really thirsty", text: $text).font(.anek(18)).focused($typing).submitLabel(.search).onSubmit(look).padding(.horizontal, 18).frame(height: 54).background(Color.panel, in: .capsule)
                Button { talk() } label: { Image(systemName: ear.state == .listening ? "stop.fill" : "mic.fill").font(.system(size: 20, weight: .semibold)).foregroundStyle(.white).frame(width: 54, height: 54).background(Color.crimson, in: .circle) }.buttonStyle(.plain).accessibilityLabel(ear.state == .listening ? "Stop listening" : "Say it")
            }
            if case .denied(let why) = ear.state { Sub(why) }
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if working { ProgressView().frame(maxWidth: .infinity).padding(20) }
                    else if let f = found { VStack(alignment: .leading, spacing: 8) { NepaliLine(ne: f.phrase.ne, ro: f.phrase.ro); Text(f.phrase.en).font(.anek(19, .semibold)) }.padding(18).background(Color.panel, in: .rect(cornerRadius: 22)) }
                    else if let note { Text(note.text).font(.anek(20, .semibold)).padding(18).frame(maxWidth: .infinity, alignment: .leading).background(Color.panel, in: .rect(cornerRadius: 22)) }
                    else if nothing { Sub("I don't have a checked line for that yet. Try it more simply, like “less sugar” or “where's the toilet”.") }
                    else { ForEach(["She's talking too fast", "Where's the bathroom?", "What do I owe you?", "Why does the verb go last?"], id: \.self) { s in Button("“\(s)”") { text = s; look() }.buttonStyle(OptionStyle()) } }
                }
            }
        }.padding(.horizontal, 20).padding(.top, 10).background(Color.ground).foregroundStyle(Color.ink)
        .onChange(of: ear.text) { if !ear.text.isEmpty { text = ear.text } }
    }
    private func talk() { Task { if ear.state == .listening { _ = await ear.stop(); look() } else { found = nil; note = nil; nothing = false; await ear.start(english: true) } } }
    private func look() {
        typing = false; let t = text; guard !t.isEmpty else { return }
        working = true; found = nil; note = nil; nothing = false
        Task {
            let h = EnglishHelper(course: app.course)
            if t.lowercased().hasPrefix("why") || t.lowercased().contains("difference") { note = await h.note(for: t) }
            if note == nil { found = await h.phrase(for: t) }
            nothing = found == nil && note == nil; working = false
        }
    }
}
