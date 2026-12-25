import NepaliCore
import SwiftUI

/// One question about the learner. They answer in their own words, which Apple's model on this iPhone reads, or tap an answer.
/// While Apple Intelligence is off or loading, it says how to turn it on, and that starting without questions works too.
struct Questions: View {
    @Environment(Store.self) private var store
    let done: () -> Void
    /// The question on the screen. It stays while answers are being tapped, and moves on only with Next.
    @State private var now: Wish.Question?
    @State private var typed = ""
    @State private var said: String?
    @State private var isReading = false
    /// "More choices" shows every answer to this one question.
    @State private var isTapping = false
    @State private var wait = Asker.wait
    @Environment(\.scenePhase) private var phase
    @FocusState private var isTyping: Bool
    private let c = Course.shared
    private var wish: Wish { store.family.wish }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Spacer(); Button("Skip the rest", action: done).font(.callout).frame(minHeight: 44) }.foregroundStyle(Color.cream.opacity(0.85))
            if let wait { TurnOn(wait: wait, start: done) } else if let q = now {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let said { Text(said).font(.callout).foregroundStyle(Color.cream.opacity(0.85)).transition(.opacity) }
                        Text(wish.text(of: q, in: c)).font(.title.weight(.bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                        if isTapping { Choices(field: q.field) } else { chips(q) }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 20)
                }.scrollBounceBehavior(.basedOnSize)
                if isTapping {
                    Button("Next") { answer("", q) }.buttonStyle(BigButton())
                } else { field(q) }
                Text("Your answers stay on this iPhone.").font(.footnote).multilineTextAlignment(.center).foregroundStyle(Color.cream.opacity(0.8)).frame(maxWidth: .infinity).padding(.top, 10)
            }
        }
        .padding(.horizontal, 20).padding(.bottom, 12).foregroundStyle(Color.cream).background(Color("Night"))
        .animation(.easeOut(duration: 0.25), value: now)
        .onAppear { if now == nil { go() } }
        .onChange(of: phase) { _, p in if p == .active { wait = Asker.wait } }
    }
    private func go() { now = wish.next; if now == nil { done() } }
    private func chips(_ q: Wish.Question) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Flow(spacing: 10) {
                ForEach(q.isVague && q.field == .people ? ["An adult", "A child"] : c.asks[q.field.rawValue]!.chips, id: \.self) { t in Button(t) { answer(t, q) }.buttonStyle(Chip()) }
                if !q.isVague { Button("More choices") { isTapping = true }.buttonStyle(Chip()) }
                Button("I'm not sure") { answer("I'm not sure", q) }.buttonStyle(Chip(quiet: true))
            }
        }.disabled(isReading)
    }
    private func field(_ q: Wish.Question) -> some View {
        HStack(alignment: .bottom, spacing: 4) {
            TextField("", text: $typed, prompt: Text("Or say it your way").foregroundStyle(Color.cream.opacity(0.75)), axis: .vertical)
                .lineLimit(1...4).focused($isTyping).padding(.vertical, 13).padding(.leading, 18).accessibilityLabel("Your answer")
                .onChange(of: typed) { _, t in if t.count > 600 { typed = String(t.prefix(600)) } }
            Button { answer(typed, q) } label: { Group { if isReading { ProgressView() } else { Image(systemName: "arrow.up").font(.body.weight(.semibold)) } }.frame(width: 48, height: 48) }
                .disabled(isReading || typed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).accessibilityLabel(isReading ? "Reading your answer" : "Send")
        }.background(.white.opacity(0.14), in: .rect(cornerRadius: 24))
    }
    private func answer(_ text: String, _ q: Wish.Question) {
        guard !isReading else { return }
        let before = wish; isTyping = false
        if isTapping { store.family { f in f.change { if !$0.asked.contains(q.field) { $0.asked.append(q.field) } } }; said = nil; isTapping = false; return go() }
        isReading = true
        Task {
            var h = Reading(); let isUnsure = Wish.isUnsure(text)
            if !isUnsure { do { h = try await Asker().read(text, asked: q, known: before) } catch { isReading = false; isTapping = true; wait = Asker.wait; return } } // the model stopped, so the same question comes as choices
            store.family { f in f.change { $0.asked.append(q.field); $0.take(h, said: text, asked: q.field) } }
            let back = c.saidBack(from: before, to: wish)
            said = isUnsure ? "That's fine. You can say it later." : back.isEmpty ? "I didn't get that, so I've left it open." : back
            typed = ""; isReading = false; go()
        }
    }
}

/// How to turn Apple Intelligence on, for an iPhone that has it but doesn't use it yet.
private struct TurnOn: View {
    let wait: Asker.Wait, start: () -> Void
    private var title: String { wait == .loading ? "Apple Intelligence is still loading" : "Turn on Apple Intelligence" }
    private var text: String {
        wait == .loading ? "Your iPhone is downloading it. That goes faster on Wi-Fi and while it's charging. Come back in a while, or start without the questions."
            : "It understands your answers here on your iPhone, so that your calls fit your family. Open Settings, then Apple Intelligence & Siri, and turn it on."
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Spacer()
            Text(title).font(.title.weight(.bold)).accessibilityAddTraits(.isHeader)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Button("Just start with family talk", action: start).buttonStyle(BigButton())
            Text("You can answer the questions later.").font(.footnote).multilineTextAlignment(.center).foregroundStyle(Color.cream.opacity(0.8)).frame(maxWidth: .infinity)
        }
    }
}

/// The answers to one question as buttons, with what goes with them: an adult or a child, and roughly which month.
struct Choices: View {
    let field: Wish.Field
    @Environment(Store.self) private var store
    private let c = Course.shared
    private var wish: Wish { store.family.wish }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let n = c.note(field) { Text(n).font(.callout).foregroundStyle(Color.cream.opacity(0.85)) }
            Flow(spacing: 10) {
                ForEach(c.choices(field)) { x in
                    let at = wish.place(of: x.id, in: field), many = field == .people || field == .wants
                    Button { change { $0.pick(x.id, in: field) } } label: { HStack(spacing: 6) { Text(x.text); if many, let at { Text(at == 1 ? "first" : "\(at)").font(.footnote).opacity(0.75) } } }
                        .buttonStyle(Chip(isOn: at != nil)).accessibilityAddTraits(at != nil ? .isSelected : [])
                }
            }
            if field == .people {
                ForEach(Array(wish.people.enumerated()), id: \.element.who) { i, p in
                    if c.relative(p.who).age == nil {
                        Text("\(p.who == "someone else" ? "Someone else" : "A younger relative"): an adult or a child?").font(.headline)
                        Flow(spacing: 10) { ForEach([("adult", "An adult"), ("child", "A child")], id: \.0) { v, t in Button(t) { change { $0.people[i].age = v } }.buttonStyle(Chip(isOn: p.age == v)) } }
                    }
                }
            }
            if field == .date, let d = wish.date {
                Text("Roughly which month?").font(.headline)
                Flow(spacing: 10) { ForEach(Wish.months(), id: \.day) { m in Button(m.name) { change { $0.date?.on = m.day } }.buttonStyle(Chip(isOn: d.on.prefix(7) == m.day.prefix(7))) } }
            }
        }
    }
    private func change(_ work: @escaping (inout Wish) -> Void) { store.family { $0.change(work) } }
}

/// What the app understood. Every line can be corrected, now or later.
struct Understood: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Wish.Field?
    @State private var isNaming = false
    private let c = Course.shared
    private var wish: Wish { store.family.wish }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Here's what I understood").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
                Text("Tap a line to correct it.").foregroundStyle(Color.cream.opacity(0.85)).padding(.top, 6).padding(.bottom, 14)
                if let m = c.missing(wish) { Text(m).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.white.opacity(0.1), in: .rect(cornerRadius: 16)).padding(.bottom, 14) }
                ForEach(c.rows(wish)) { r in row(r.name, r.text) { editing = r.id } }
                if wish.lead != nil { row("You call them", store.family.word()?.ne ?? "Not said yet", isNepali: store.family.word() != nil) { isNaming = true } }
                if !wish.words.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("In your words").font(.footnote).foregroundStyle(Color.cream.opacity(0.85)); Text("“\(wish.words)”")
                        Button("Remove") { store.family { $0.wish.words = "" } }.font(.callout).frame(minHeight: 44)
                    }.padding(.top, 14)
                }
            }.padding(20)
        }
        .safeAreaInset(edge: .bottom) { Button("Done") { dismiss() }.buttonStyle(BigButton()).padding(.horizontal, 20).padding(.vertical, 10).background(Color("Night").ignoresSafeArea()) }
        .foregroundStyle(Color.cream).background(Color("Night"))
        .sheet(item: $editing) { f in
            ScrollView { VStack(alignment: .leading, spacing: 16) { Text(c.asks[f.rawValue]!.ask).font(.title2.weight(.bold)); Choices(field: f); Button("Done") { editing = nil }.buttonStyle(BigButton()) }.padding(20).padding(.top, 14) }
                .foregroundStyle(Color.cream).presentationBackground(Color("Night")).presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $isNaming) {
            ScrollView { NamePicker(question: c.asking(wish), now: store.family.callword) { v in store.family { $0.callword = v }; isNaming = false }.padding(20).padding(.top, 14) }
                .foregroundStyle(Color.cream).presentationBackground(Color("Night")).presentationDetents([.medium, .large])
        }
    }
    private func row(_ name: String, _ text: String, isNepali: Bool = false, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) { Text(name).font(.footnote).foregroundStyle(Color.cream.opacity(0.85)); Text(text).font(isNepali ? .nepali(22, relativeTo: .body) : .body.weight(.semibold)).multilineTextAlignment(.leading) }
                Spacer(minLength: 12); Text("Change").font(.footnote).foregroundStyle(Color.cream.opacity(0.85))
            }.padding(.vertical, 12).frame(minHeight: 60).contentShape(.rect).overlay(alignment: .bottom) { Color.cream.opacity(0.2).frame(height: 0.5) }
        }.buttonStyle(.plain)
    }
}
extension Wish.Field: @retroactive Identifiable { public var id: String { rawValue } }

/// The twelve calls in this learner's order.
struct FamilyPath: View {
    @Environment(Store.self) private var store
    @State private var isCorrecting = false
    private let c = Course.shared

    var body: some View {
        let w = store.family.wish, r = w.path(), passed = store.family.passed, now = r.units.first { !passed.contains($0) }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Your path").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
                Text(c.opening(w)).foregroundStyle(Color.cream.opacity(0.85)).padding(.top, 6)
                Button("Change it") { isCorrecting = true }.font(.body.weight(.semibold)).frame(minHeight: 44)
                if let s = c.standIn(w) { Text(s).font(.callout).foregroundStyle(Color.cream.opacity(0.85)) }
                part("The quick call", "Everyone starts here. Four calls, each a little longer.")
                ForEach(r.units.prefix(4), id: \.self) { stop($0, w, r, isPassed: passed.contains($0), isNow: $0 == now) }
                part(c.isMade(w) ? "Then, in your order" : "Then, everyone at home", c.order(w, r))
                ForEach(r.units.dropFirst(4), id: \.self) { n in
                    stop(n, w, r, isPassed: passed.contains(n), isNow: n == now)
                    if n == 7 { Stop(title: "Dinner with \(c.isAlone(w) ? "a" : "the") family", notes: ["A visit, once you've talked about food"], isVisit: true) }
                }
            }.padding(20)
        }
        .foregroundStyle(Color.cream).background(Color("Night"))
        .fullScreenCover(isPresented: $isCorrecting) { Understood() }
    }
    private func part(_ t: String, _ sub: String) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(t).font(.title2.weight(.bold)).accessibilityAddTraits(.isHeader); Text(sub).font(.callout).foregroundStyle(Color.cream.opacity(0.85)) }.padding(.top, 28).padding(.bottom, 12)
    }
    private func stop(_ n: Int, _ w: Wish, _ r: Route, isPassed: Bool, isNow: Bool) -> Stop {
        Stop(title: c[n].title, notes: [c.reason(n, w, r), n == 6 ? "Your camera joins in here" : nil].compactMap { $0 }, isPassed: isPassed, isNow: isNow)
    }
    private struct Stop: View {
        let title: String, notes: [String]; var isPassed = false, isNow = false, isVisit = false
        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Circle().strokeBorder(Color.cream.opacity(isNow || isPassed ? 1 : 0.5), lineWidth: 1.5).background(Circle().fill(isPassed ? Color.cream : .clear)).frame(width: isVisit ? 9 : 13, height: isVisit ? 9 : 13).frame(width: 14)
                VStack(alignment: .leading, spacing: 2) { Text(title).font(isNow ? .body.weight(.bold) : .body.weight(.medium)); ForEach(notes, id: \.self) { Text($0).font(.footnote).foregroundStyle(Color.cream.opacity(0.85)) } }
                Spacer(minLength: 0); if isPassed { Text("Yours").font(.footnote) }
            }.padding(.vertical, 9).accessibilityElement(children: .combine).accessibilityValue(isNow ? "You're here" : "")
        }
    }
}

struct Chip: ButtonStyle {
    var isOn = false, quiet = false
    func makeBody(configuration x: Configuration) -> some View {
        x.label.font(.body.weight(.medium)).multilineTextAlignment(.leading).padding(.horizontal, 16).padding(.vertical, 10).frame(minHeight: 46)
            .foregroundStyle(isOn ? Color(hex: 0x16050B) : Color.cream).background(isOn ? AnyShapeStyle(Color.cream) : AnyShapeStyle(.white.opacity(quiet ? 0.001 : 0.12)), in: .capsule)
            .overlay(Capsule().strokeBorder(Color.cream.opacity(isOn ? 0 : 0.45))).opacity(x.isPressed ? 0.7 : 1).contentShape(.capsule)
    }
}
/// Words one after another, onto the next row when one is full.
struct Flow: Layout {
    var spacing: CGFloat = 8
    private func places(_ width: CGFloat, _ s: Subviews) -> (at: [CGRect], high: CGFloat) {
        var out: [CGRect] = [], x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0
        for v in s {
            let z = v.sizeThatFits(ProposedViewSize(width: width, height: nil)), w = min(z.width, width)
            if x > 0, x + w > width + 0.5 { x = 0; y += row + spacing; row = 0 }
            out.append(CGRect(x: x, y: y, width: w, height: z.height)); x += w + spacing; row = max(row, z.height)
        }
        return (out, y + row)
    }
    func sizeThatFits(proposal p: ProposedViewSize, subviews s: Subviews, cache: inout ()) -> CGSize { let w = p.width ?? 340; return CGSize(width: w, height: places(w, s).high) }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews s: Subviews, cache: inout ()) {
        for (v, r) in zip(s, places(b.width, s).at) { v.place(at: CGPoint(x: b.minX + r.minX, y: b.minY + r.minY), proposal: ProposedViewSize(r.size)) }
    }
}
