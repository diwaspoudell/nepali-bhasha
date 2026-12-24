import NepaliCore
import SwiftUI

/// The evening is over: how it went, what you said, and when it comes back.
struct Afterwards: View {
    let night: Night, done: () -> Void
    @Environment(Store.self) private var store
    @State private var reel = Reel()

    var body: some View {
        let paper = Color(hex: night.inks.paper)
        GeometryReader { g in
            ZStack(alignment: .top) {
                paper.ignoresSafeArea()
                FilmView(reel: reel).frame(height: g.size.height * 0.62).overlay(LinearGradient(stops: [.init(color: .clear, location: 0.2), .init(color: paper.opacity(0.8), location: 0.5), .init(color: paper, location: 0.8)], startPoint: .top, endPoint: .bottom)).ignoresSafeArea().accessibilityHidden(true)
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        result.shadow(color: .black, radius: 7).padding(.bottom, 28)
                        Text("You said \(night.said.count) \(night.said.count == 1 ? "thing" : "things") in Nepali tonight").font(.title3.weight(.bold)).padding(.bottom, 4).accessibilityAddTraits(.isHeader)
                        ForEach(night.said, id: \.ne) { s in
                            Button { Task { if let l = store.learner.aloud(s.ne) { await Player.shared.say(l) } } } label: {
                                HStack(alignment: .firstTextBaseline, spacing: 12) { Text(s.ne).font(.nepali(21, relativeTo: .body)).multilineTextAlignment(.leading); Spacer(minLength: 0); Text(how(s.how)).font(.subheadline).opacity(0.8) }.frame(minHeight: 46).contentShape(.rect)
                            }.buttonStyle(.plain).overlay(alignment: .bottom) { Color.cream.opacity(0.24).frame(height: 0.5) }
                        }
                        Text(back).font(.subheadline).opacity(0.85).padding(.top, 14)
                    }.padding(.horizontal, 22).padding(.top, max(90, g.size.height * 0.2)).padding(.bottom, 20)
                }
            }
        }
        .safeAreaInset(edge: .bottom) { Button("Done for tonight", action: done).buttonStyle(BigButton()).padding(.horizontal, 22).padding(.vertical, 8).background(paper) }
        .foregroundStyle(Color.cream).preferredColorScheme(.dark)
        .onAppear { reel.cut(to: night.scene == "taxi" ? .ride : .house) }
    }

    @ViewBuilder private var result: some View {
        switch night.run {
        case .taxi(let t):
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { Text("रु").font(.nepali(36)); Text(t.fare.nepali).font(.nepali(72)) }.accessibilityElement(children: .ignore).accessibilityLabel("\(t.fare) rupees")
                Text(t.verdict)
                if t.fare < 1000 {
                    HStack(alignment: .top, spacing: 22) {
                        ForEach(Content.shared.buys, id: \.ne) { b in
                            let can = 1000 - t.fare >= b.price + 50
                            VStack(alignment: .leading, spacing: 0) { Text(b.ne).font(.nepali(27)).strikethrough(!can); Text(b.en).font(.footnote).opacity(0.85) }.opacity(can ? 1 : 0.5).accessibilityElement(children: .ignore).accessibilityLabel(can ? b.en : "not \(b.en)")
                        }
                    }.padding(.top, 8)
                    Text("What the \(1000 - t.fare) you kept will buy").font(.subheadline)
                }
            }
        case .dinner(let d):
            VStack(alignment: .leading, spacing: 6) { Text(d.isFamily ? d.score.high : d.score.low).font(.nepali(72)).minimumScaleFactor(0.6).lineLimit(1).accessibilityLabel(d.isFamily ? d.score.close : d.score.far); Text(d.verdict) }
        case .seat: EmptyView()
        }
    }
    private func how(_ a: Answer?) -> String { switch a { case nil: "new"; case .easy: "on your own"; case .helped: "with a little help"; case .missed: "slipped" } }
    private var back: String {
        let n = night.new.count, today = Learner.day()
        return (n > 0 ? "\(n) new \(n == 1 ? "line" : "lines") tonight. " : "") + "They come back \(When.day(store.learner.nextDue(after: today), today: today)), before they fade."
    }
}

/// "tomorrow", "on Friday", "in 2 weeks".
enum When {
    static func name(_ day: Int, today: Int) -> String { Date.now.addingTimeInterval(Double(day - today) * 86400).formatted(.dateTime.weekday(.wide)) }
    static func day(_ d: Int, today: Int) -> String {
        d <= today ? "today" : d == today + 1 ? "tomorrow" : d < today + 7 ? "on \(name(d, today: today))" : "in \(Int((Double(d - today) / 7).rounded())) week\(d - today < 11 ? "" : "s")"
    }
}
