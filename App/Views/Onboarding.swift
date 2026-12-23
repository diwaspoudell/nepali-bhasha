import SwiftUI

struct WelcomeView: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [Color(red: 0.15, green: 0.27, blue: 0.66), Color(red: 0.56, green: 0.56, blue: 0.85), Color(red: 1, green: 0.76, blue: 0.69)], startPoint: .top, endPoint: .bottom)
            Image("hero").resizable().scaledToFit().accessibilityHidden(true)
        }.ignoresSafeArea()
        .overlay {
            VStack(alignment: .leading, spacing: 10) {
                Text("Learn Nepali by talking to people").font(.anek(43, .heavy, relativeTo: .largeTitle)).lineSpacing(-6)
                Text("Climb from Kathmandu to Everest Base Camp, one conversation at a time.").font(.anek(18))
                Spacer()
                Button("Find my starting point") { app.phase = .reason }.buttonStyle(.big)
            }.foregroundStyle(.white).padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 16)
        }
    }
}

struct ReasonView: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundIcon(name: "chevron.left", label: "Back") { app.phase = .welcome }.padding(.vertical, 10)
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Who will you speak Nepali with?").font(.anek(34, .heavy, relativeTo: .largeTitle))
                    Text("Your first conversations follow from this.").font(.anek(17)).foregroundStyle(Color.soft).padding(.bottom, 12)
                    ForEach(app.course.reasons) { r in
                        Button { app.progress.reason = r.id } label: { VStack(alignment: .leading, spacing: 0) { Text(r.en); Text("First: tea. Then: \(r.next.lowercased())").font(.anek(16)).foregroundStyle(Color.soft) } }
                            .buttonStyle(OptionStyle(mark: app.progress.reason == r.id ? .chosen : .plain)).accessibilityAddTraits(app.progress.reason == r.id ? .isSelected : [])
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("Continue") { app.phase = .check }.buttonStyle(.big).padding(.vertical, 14)
        }.padding(.horizontal, 20).background(Color.ground)
    }
}

struct CheckView: View {
    @Environment(AppModel.self) private var app
    @State private var check = LevelCheck(bank: Course.shared.check)
    @State private var q: Course.Question?
    @State private var shown: [Course.Answer] = []
    @State private var picked: [Int] = []
    @State private var right: Bool?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RoundIcon(name: "chevron.left", label: "Back") { app.phase = .reason }
                HStack(spacing: 5) { ForEach(0..<LevelCheck.length, id: \.self) { i in Capsule().fill(i < check.asked.count ? Color.lake : .rule).frame(height: 7) } }
                    .accessibilityElement().accessibilityLabel("Question \(check.asked.count) of \(LevelCheck.length)")
            }.padding(.horizontal, 16).padding(.vertical, 10)
            if let q {
                ScrollView { question(q).padding(.horizontal, 20).padding(.top, 8) }.id(q.id)
                if let right { Feedback(good: right, title: right ? "Yes" : picked.isEmpty ? "Good to know" : "Not quite", text: q.tip ?? (right ? "" : "It's “\(q.ordering ? q.answers.map(\.text).joined(separator: " ") + "।" : q.answers[0].text)”.")) { advance() } }
                else { Button("I don't know yet") { settle(false) }.buttonStyle(.quiet).padding(.bottom, 14) }
            }
        }.background(Color.ground).onAppear { if q == nil { advance() } }
    }

    @ViewBuilder private func question(_ q: Course.Question) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if check.asked.count == 1, right == nil { Text("Six quick ones. They get harder when you're right and easier when you're not.").font(.anek(17)).foregroundStyle(Color.soft) }
            HStack(spacing: 14) {
                if let w = q.who { Image("\(w)-\(right == nil ? "ok" : right! ? "glad" : "hmm")").resizable().frame(width: 84, height: 84).clipShape(.circle).accessibilityHidden(true) }
                Text(q.question).font(.anek(25, .heavy, relativeTo: .title2))
            }
            if let s = q.say { Text("“\(s)”").font(.anek(36, .bold, relativeTo: .title)) }
            if let ne = q.ne { NepaliLine(ne: ne, ro: q.ro, size: q.scriptOnly ? 58 : 36, speaks: !q.scriptOnly || right != nil) }
            if q.ordering { OrderTiles(tiles: shown, picked: $picked, locked: right != nil).padding(.top, 8).onChange(of: picked) { if picked.count == q.answers.count, right == nil { settle(picked.map { shown[$0] } == q.answers) } } }
            else {
                VStack(spacing: 10) {
                    ForEach(shown.indices, id: \.self) { i in
                        Button { picked = [i]; settle(shown[i] == q.answers[0]) } label: { VStack(alignment: .leading, spacing: 0) { Text(shown[i].text); if let r = shown[i].ro { Text(r).font(.anek(16)).foregroundStyle(Color.soft) } } }
                            .buttonStyle(OptionStyle(mark: right == nil ? .plain : shown[i] == q.answers[0] ? .good : picked.contains(i) ? .off : .plain)).disabled(right != nil)
                    }
                }.padding(.top, 8)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func settle(_ ok: Bool) { guard let q, right == nil else { return }; check.answer(q, right: ok); withAnimation(.snappy) { right = ok } }
    private func advance() {
        right = nil; picked = []
        if let n = check.next() { q = n; shown = n.answers.shuffled() } else { app.finishCheck(check) }
    }
}

struct RidgeView: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        let best = Skill.allCases.max { app.score($0) < app.score($1) }!
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Your starting ridge").font(.anek(34, .heavy, relativeTo: .largeTitle))
                    Text(app.score(best) < 24 ? "A clear start. Everything you learn from here will show." : "Your highest peak is \(best.title.lowercased()). Each peak is one skill, and practice raises them.").font(.anek(17))
                    RidgeCard()
                }.padding(20).padding(.top, 60).background(Color.ridgePanel)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Your first stop, built from that").font(.anek(24, .heavy, relativeTo: .title2)).padding(.bottom, 6)
                    ForEach(Round.allCases, id: \.self) { r in
                        let on = app.rounds.contains(r)
                        row(on ? "arrow.right" : "checkmark", r.title, struck: !on)
                    }
                    row("bubble.left.fill", "Order tea from Didi", struck: false)
                }.padding(20)
            }.ignoresSafeArea(edges: .top)
            Button("Take me to the trail") { app.progress.started = true; app.phase = .home }.buttonStyle(.big).padding(.horizontal, 20).padding(.vertical, 14)
        }.background(Color.ground)
    }
    private func row(_ icon: String, _ t: String, struck: Bool) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) { Image(systemName: icon).foregroundStyle(Color.lake).frame(width: 24); Text(t).font(.anek(17, struck ? .medium : .semibold)).strikethrough(struck).foregroundStyle(struck ? Color.soft : .ink); Spacer() }.frame(minHeight: 46)
            Divider()
        }.accessibilityElement(children: .combine).accessibilityLabel(struck ? "\(t), skipped, you know this" : t)
    }
}
