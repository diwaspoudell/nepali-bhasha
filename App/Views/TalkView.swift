import SwiftUI
import UserNotifications

struct TalkView: View {
    @Environment(AppModel.self) private var app
    enum Item: Identifiable { case didi(Int, Course.Line), me(Int, Course.Reply), coach(Int, Course.Reply); var id: Int { switch self { case .didi(let i, _), .me(let i, _), .coach(let i, _): i } } }
    @State private var log: [Item] = []
    @State private var turn = 0
    @State private var options: [Course.Reply] = []
    @State private var goals = 0
    @State private var good = 0
    @State private var missed: [String] = []
    @State private var mood = "ok"
    @State private var busy = false
    @State private var open: Int?
    @State private var help = false
    @State private var gain: Int?
    private let talk = Course.shared.talk

    var body: some View {
        if let gain { WinView(gain: gain, missed: missed, good: good) } else {
            VStack(spacing: 0) {
                Stall(mood: mood).frame(height: 218).clipped().ignoresSafeArea(edges: .top).overlay(alignment: .topLeading) { RoundIcon(name: "xmark", label: "Leave") { app.cover = nil }.padding(.leading, 14) }
                HStack(spacing: 6) { ForEach(talk.goals.indices, id: \.self) { i in Label(talk.goals[i], systemImage: i < goals ? "checkmark.circle.fill" : "circle").font(.anek(14, .semibold)).labelStyle(.tight).foregroundStyle(i < goals ? Color.good : .soft).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity) } }.padding(.horizontal, 10).padding(.vertical, 9).padding(.top, -52)
                Divider()
                ScrollViewReader { r in
                    ScrollView {
                        VStack(spacing: 10) { ForEach(log) { bubble($0).transition(.opacity.combined(with: .move(edge: .bottom))) }; if busy { Image(systemName: "ellipsis").font(.title2).symbolEffect(.variableColor.iterative).foregroundStyle(Color.soft).padding(14).background(Color.panel, in: .capsule).frame(maxWidth: .infinity, alignment: .leading).accessibilityLabel("Didi is answering") }; Color.clear.frame(height: 1).id("end") }.padding(14)
                    }.onChange(of: log.count) { withAnimation { r.scrollTo("end", anchor: .bottom) } }.onChange(of: busy) { withAnimation { r.scrollTo("end", anchor: .bottom) } }
                }
                Divider()
                VStack(spacing: 7) {
                    if turn >= talk.turns.count { Button("Finish your tea") { withAnimation { gain = app.finishTalk(good: good, missed: missed) } }.buttonStyle(.big).disabled(busy).padding(.bottom, 6) }
                    else {
                        ForEach(options, id: \.ne) { o in Button { reply(o) } label: { VStack(alignment: .leading, spacing: 0) { Text(o.ne).font(.anek(17, .semibold)); Text(o.ro).font(.anek(15)).foregroundStyle(Color.soft) } }.buttonStyle(OptionStyle()).disabled(busy) }
                        Button("Stuck? Say it in English") { help = true }.buttonStyle(.quiet)
                    }
                }.padding(.horizontal, 14).padding(.top, 8)
            }.background(Color.ground).onAppear { if log.isEmpty { say(talk.turns[0].line); options = talk.turns[0].replies.shuffled() } }
            .sheet(isPresented: $help) { HelpView(inSheet: true).presentationDetents([.large]).presentationBackground(Color.ground) }
        }
    }

    @ViewBuilder private func bubble(_ it: Item) -> some View {
        switch it {
        case .didi(let i, let l):
            VStack(alignment: .leading, spacing: 3) {
                Text(l.ne).font(.anek(20, .semibold)); Text(l.ro).font(.anek(16)).foregroundStyle(Color.soft)
                if open == i { Divider(); Text(l.en).font(.anek(16)) }
                HStack(spacing: 18) { Button(open == i ? "Hide" : "Meaning") { withAnimation(.snappy) { open = open == i ? nil : i } }; Button("Listen") { Voice.shared.say(l.ne) } }.font(.anek(15, .bold)).foregroundStyle(Color.lake).buttonStyle(.plain).padding(.top, 3)
            }.fixedSize(horizontal: false, vertical: true).padding(.horizontal, 14).padding(.vertical, 10).background(Color.panel, in: .rect(cornerRadii: .init(topLeading: 20, bottomLeading: 6, bottomTrailing: 20, topTrailing: 20))).padding(.trailing, 50).frame(maxWidth: .infinity, alignment: .leading)
        case .me(_, let r):
            VStack(alignment: .leading, spacing: 2) { Text(r.ne).font(.anek(20, .semibold)); Text(r.ro).font(.anek(16)).opacity(0.85) }.foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 10)
                .background(Color(red: 0.12, green: 0.27, blue: 0.62), in: .rect(cornerRadii: .init(topLeading: 20, bottomLeading: 20, bottomTrailing: 6, topTrailing: 20))).padding(.leading, 50).frame(maxWidth: .infinity, alignment: .trailing)
        case .coach(_, let r):
            VStack(alignment: .leading, spacing: 2) { if let b = r.better { Text(b).font(.anek(18, .bold)) }; Text(r.coach).font(.anek(16)) }.fixedSize(horizontal: false, vertical: true).padding(.horizontal, 14).padding(.vertical, 9)
                .background(r.fit > 0 ? Color.goodPanel : .offPanel, in: .rect(cornerRadius: 16)).padding(.leading, 34).frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
    private func say(_ l: Course.Line) { log.append(.didi(log.count, l)) }
    private func reply(_ o: Course.Reply) {
        withAnimation(.snappy) { log.append(.me(log.count, o)); log.append(.coach(log.count, o)) }
        if o.fit > 0 { good += 1 } else { missed.append(o.better ?? o.ne) }
        if turn < talk.goals.count { goals = turn + 1 }
        // a reply can bring its own answer, which already holds the next line
        let line = o.answer ?? (turn + 1 < talk.turns.count ? talk.turns[turn + 1].line : talk.bye)
        busy = true
        Task {
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.snappy) { busy = false; mood = o.fit == 2 ? "glad" : o.fit == 1 ? "ok" : "hmm"; say(line); turn += 1; options = turn < talk.turns.count ? talk.turns[turn].replies.shuffled() : [] }
        }
    }
}
struct TightLabel: LabelStyle { func makeBody(configuration c: Configuration) -> some View { HStack(spacing: 4) { c.icon; c.title } } }
extension LabelStyle where Self == TightLabel { static var tight: TightLabel { TightLabel() } }

struct Stall: View {
    let mood: String
    var body: some View {
        GeometryReader { g in
            let k = max(g.size.width / 390, g.size.height / 270)
            ZStack(alignment: .topLeading) {
                Image("stall-\(mood)").resizable().frame(width: 390 * k, height: 270 * k)
                Text("चिया पसल").font(.custom("Anek Devanagari", fixedSize: 19 * k).weight(.heavy)).foregroundStyle(Color(red: 1, green: 0.95, blue: 0.84)).frame(width: 84 * k, height: 34 * k).minimumScaleFactor(0.6).position(x: 111 * k, y: 86 * k)
            }.frame(width: g.size.width, height: g.size.height)
        }.accessibilityElement().accessibilityLabel("Didi at her tea stall")
    }
}

struct WinView: View {
    @Environment(AppModel.self) private var app
    let gain: Int, missed: [String], good: Int
    @State private var shown = 0
    @State private var reminder: String?
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("You just ordered tea in Nepali").font(.anek(36, .heavy, relativeTo: .largeTitle))
                    Text("\(shown.formatted()) m").font(.anek(74, .heavy, relativeTo: .largeTitle)).contentTransition(.numericText(value: Double(shown)))
                    Text("Up \(gain) m. \((app.course.stops[1].metres - app.progress.metres).formatted()) m to \(app.course.stops[1].name).").font(.anek(18))
                    RidgeCard(light: true).padding(.vertical, 6)
                    if let m = missed.last { VStack(alignment: .leading, spacing: 0) { Text("Bring back tomorrow").font(.anek(16, .semibold)).opacity(0.8); Text(m).font(.anek(23, .bold)) }.frame(maxWidth: .infinity, alignment: .leading).padding(16).background(.white.opacity(0.12), in: .rect(cornerRadius: 20)) }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(22).padding(.top, 20)
            }
            VStack(spacing: 4) {
                Button("Back to the trail") { app.cover = nil }.buttonStyle(.big)
                Button(reminder ?? "Remind me tomorrow") { Task { reminder = await Reminder.set(for: missed.last) } }.font(.anek(17, .semibold)).frame(minHeight: 46).disabled(reminder != nil)
            }.padding(.horizontal, 20).padding(.bottom, 8)
        }.foregroundStyle(.white).background(Color(red: 0.09, green: 0.2, blue: 0.6)).sensoryFeedback(.success, trigger: shown)
        .onAppear { shown = app.progress.metres - gain; withAnimation(.smooth(duration: 1.1).delay(0.3)) { shown = app.progress.metres } }
    }
}
enum Reminder {
    /// One reminder, a day from now, only when asked for.
    static func set(for line: String?) async -> String {
        let c = UNUserNotificationCenter.current()
        guard (try? await c.requestAuthorization(options: [.alert, .sound])) == true else { return "Notifications are off in Settings" }
        let n = UNMutableNotificationContent(); n.title = "Didi has the kettle on"; n.body = line.map { "Bring back: \($0)" } ?? "Two minutes to keep yesterday's words."; n.sound = .default
        try? await c.add(UNNotificationRequest(identifier: "tomorrow", content: n, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 86400, repeats: false)))
        return "See you tomorrow"
    }
}
