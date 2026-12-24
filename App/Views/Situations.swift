import NepaliCore
import SwiftUI

/// Tonight's situation, and what lies ahead.
struct Situations: View {
    let play: (String) -> Void
    @Environment(Store.self) private var store
    private let content = Content.shared
    private var me: Learner { store.learner }
    private var today: Int { Learner.day() }
    private var isDone: Bool { me.evenings.last?.day == today }

    var body: some View {
        let next = me.plan()
        let c = cover(content.covers.first { $0.id == next.scene }!)
        NavigationStack {
            GeometryReader { g in ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(opening).foregroundStyle(isDone ? .primary : .secondary).padding(.horizontal, 20)
                    if isDone {
                        Text("The next ones are due back \(When.day(me.nextDue(after: today), today: today)).").foregroundStyle(.secondary).padding(.horizontal, 20).padding(.top, 6)
                        Button("One more evening") { play(next.scene) }.buttonStyle(BigButton(quiet: true)).padding(20)
                    } else {
                        Button { play(c.id) } label: {
                            VStack(alignment: .leading, spacing: 2) { CoverView(cover: c, size: 104, tall: min(400, max(240, g.size.height * 0.62)), corner: 16); Text(c.title).font(.title2.weight(.bold)).padding(.top, 12); Text(reason(next.reason) ?? c.line).foregroundStyle(.secondary) }.contentShape(.rect)
                        }.buttonStyle(.plain).padding(.horizontal, 20).padding(.top, 14).accessibilityElement(children: .combine).accessibilityIdentifier("tonight")
                    }
                    Text(isDone ? "What's ahead" : "After that").font(.title3.weight(.bold)).padding(.horizontal, 20).padding(.top, 28).accessibilityAddTraits(.isHeader)
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 16) { ForEach(content.covers.filter { isDone || $0.id != c.id }) { book($0) } }.padding(.horizontal, 20).padding(.vertical, 12)
                    }.scrollIndicators(.hidden)
                    Text(content.credit).font(.footnote).foregroundStyle(.secondary).padding(20)
                }
            } }
            .background(Color("Night")).navigationTitle(isDone ? "Enough for tonight" : me.evenings.isEmpty ? "Tonight" : When.name(today, today: today) + " evening")
        }
    }
    private func cover(_ raw: Cover) -> Cover { // the dinner cover word is the learner's word for her
        var x = raw
        if x.id == "dinner", let have = me.terms["mother"] { x.word = AddressTerm(have).ne; x.ro = AddressTerm(have).ro }
        return x
    }
    @ViewBuilder private func book(_ raw: Cover) -> some View {
        let x = cover(raw)
        let label = VStack(alignment: .leading, spacing: 2) {
            CoverView(cover: x, size: 50, tall: 212, corner: 8)
            Text(x.title).font(.callout.weight(.semibold)).padding(.top, 8); Text(share(x)).font(.subheadline).foregroundStyle(.secondary)
        }.frame(width: 158, alignment: .leading).multilineTextAlignment(.leading).contentShape(.rect)
        if x.playable { Button { play(x.id) } label: { label }.buttonStyle(.plain).accessibilityElement(children: .combine) } else { label.opacity(0.75).accessibilityElement(children: .combine).accessibilityHint("Not ready yet") }
    }
    private func share(_ x: Cover) -> String {
        guard x.playable else { return "Coming later. " + x.line }
        let all = content.items.filter { $0.scene == x.id && !$0.isListening }, mine = all.filter { me.strength($0.id) > 1 }.count
        return mine > 0 ? "\(mine) of its \(all.count) lines are already yours" : x.line
    }
    private func reason(_ r: Learner.Reason) -> String? {
        let taxi = me.plan().scene == "taxi"
        return switch r {
        case .first: nil
        case .again: "Same rank, different drivers. This time you know more."
        case .holdFirst: taxi ? "The same words again, until they hold. Different drivers." : "The same table, until the words hold."
        case .invitedBack: "She's asked you back."
        case .change: taxi ? "After midnight. They start higher and wait less." : "A second invitation."
        }
    }
    private var opening: String {
        if isDone, let e = me.evenings.last {
            let open = me.open(), can = me.tally
            return (can.isEmpty ? open > 0 ? "You've met \(open) \(open == 1 ? "line" : "lines"). Next time they start to hold." : "" : "You can say \(can) now\(open > 0 ? ", and you've met \(open) more" : "").")
                + (e.good ? "" : e.misses > 0 ? " It didn't go your way, so the lines that slipped come back first." : e.scene == "dinner" ? " She'll ask you back, and longer lines will warm her up." : " He could have gone lower. You'll know more next time.")
        }
        guard !me.evenings.isEmpty else { return "One evening, one situation. It takes a few minutes." }
        let due = me.due(today: today).count, new = content.items.contains { $0.scene == me.plan().scene && !$0.isListening && me.strength($0.id) == 0 }
        return (due > 0 ? "\(due) \(due == 1 ? "line" : "lines") from last time \(due == 1 ? "is" : "are") about to fade. You'll need \(due == 1 ? "it" : "them") tonight." : "Everything from last time still holds.") + (new ? " Something new, too." : "")
    }
}

extension Learner {
    /// "3 words, 1 phrase and 2 sentences", or nothing.
    var tally: String {
        zip(Item.Level.allCases, ["word", "phrase", "sentence"]).compactMap { l, n in let k = owned(l); return k == 0 ? nil : "\(k) \(n)\(k == 1 ? "" : "s")" }.formatted(.list(type: .and))
    }
}
