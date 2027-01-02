import NepaliCore
import SwiftUI

@main
struct NepaliBhashaApp: App {
    @State private var store = Store()
    var body: some Scene {
        WindowGroup { Root().environment(store) }
            .backgroundTask(.urlSession("com.diwaspoudel.nepalibhasha.talk")) { await MainActor.run { _ = Supplies.shared.state } } // a file came in while the app was closed: it's put where it belongs
    }
}

/// Which screen is showing. The app is the free talk: the first opening leads there, and after that it opens on the two of them. The set lines are practice, behind "You".
struct Root: View {
    private enum Screen { case start(Start.Step), arriving, people, scene(Playing), who(Place), talk(Talking), noticed, questions, home([Standing.Offer]), you, page(String) }
    @Environment(Store.self) private var store
    @State private var screen: Screen?
    @State private var chooser = Chooser()

    var body: some View {
        ZStack {
            Color("Night").ignoresSafeArea()
            switch screen {
            case nil: Color.clear
            case .start(let s): Start(done: { front() }, step: s).transition(.comes)
            case .arriving: Arriving(on: { talk(TalkRules.shared.places[0]) }, warm: practise, you: { show(.you) }).transition(.comes)
            case .people: People(talk: { meet($0) }, you: { show(.you) }).transition(.comes).task { if !Autopilot.isFast { try? await Talker.shared.wake(); if !Task.isCancelled { Remembered.thinkAhead(speaks: store.family.speaks == .new ? "beginner" : "", wants: store.family.wish.wants ?? []) } } } // open already when they tap, and each has something to say
            case .scene(let p): SceneView(playing: p, leave: { p.leave(); front() }).id(p.id).transition(.comes)
            case .who(let p): ScrollView { Who(they: p.person == "buwa" ? "he" : "she") { k in store.family { $0.kin[p.person == "buwa" ? "father" : "mother"] = k }; talk(p) }.padding(22) }.foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).transition(.comes)
            case .talk(let t): TalkingView(talking: t) { t.leave(); front() }.id(t.id).transition(.comes)
            case .noticed: Noticed { store.family.wish.asked.isEmpty ? show(.questions) : home() }.transition(.comes)
            case .questions: Questions { chooser.think(store.family); home() }.transition(.comes)
            case .home(let o): Home(offers: o, play: { play($0) }, back: front).transition(.comes)
            case .you: You(again: { play(nil) }, practise: practise, done: { chooser.think(store.family); front() }).transition(.comes)
            case .page(let p): if p == "understood" { Understood() } else if p == "heard" { Heard().foregroundStyle(Color.cream) } else if p == "remembered" { Memories().foregroundStyle(Color.cream) } else if p == "quick" { Quick().foregroundStyle(Color.cream) } else { NavigationStack { Trial() } }
            }
        }
        .onChange(of: store.family.standing.speed) { if case .home = screen { home() } }
        .task { Task.detached(priority: .utility) { _ = Asker.isReady } // asking for Apple's model the first time can take a while, and the questions mustn't wait for it
            await Task.detached(priority: .userInitiated) { _ = TalkRules.shared; _ = Recall.shared }.value // a big list of words: read here, or the first screen with the two of them stands still while it is
            if screen == nil { Openings.note("the app started"); Autopilot.start(store, go: go); if screen == nil { front() }; if case .people = screen, let t = Unfinished.take(store.family.kin, store.family.wish.wants ?? [], speaks: store.family.speaks ?? .some) { Openings.note("iOS had closed the app in the middle of a talk"); show(.talk(t)); t.start() } } }
    }
    private func show(_ s: Screen) { Player.shared.stop(); screen = s }
    private func home() { store.updateWidget(); show(.home(chooser.offers(store.family))) }
    /// Nil is the first visit. The scenes after this one are thought about as soon as it's counted.
    private func play(_ s: Situation?) {
        let n = store.family.standing.n, p = Playing(store: store) { f in if f.standing.n > n { chooser.think(f) } }
        show(.scene(p)); Autopilot.play(p)
        p.start(s) { all in if s == nil { store.updateWidget(); show(.noticed) } else if all { store.updateWidget(); show(.you) } else { home() } }
    }
    /// Where the app opens, and where everything leads back to.
    private func front() {
        store.updateWidget(); let isAsked = store.family.speaks != nil
        show(!isAsked ? .start(.hello) : store.family.kin["mother"] == nil ? .start(.she) : store.family.kin["father"] == nil ? .start(.he) : Supplies.shared.state == .ready ? .people : .arriving)
    }
    /// The set lines: the first visit, and after it the scene that comes next.
    private func practise() { Task { await Talker.shared.rest("for the set lines") }; store.family.hasVisited || store.family.standing.n > 0 ? home() : play(nil) }
    /// Nobody gets a word that the learner didn't give, so whoever isn't known yet is asked for first.
    private func meet(_ p: Place) { if store.family.kin[p.voice] == nil { show(.who(p)) } else { talk(p) } }
    private func talk(_ p: Place) {
        let t = Talking(p, speaks: store.family.speaks ?? .some, kin: store.family.kin, wants: store.family.wish.wants ?? []); show(.talk(t)); t.start()
    }
    private func go(_ to: String) {
        switch to { case "home": home(); case "visit": play(nil); case "you": show(.you); case "questions": show(.questions); case "noticed": show(.noticed); case "start": show(.start(.hello)); case "speaks": show(.start(.speaks)); case "arriving": show(.arriving); case "people": show(.people); case "front": front()
        #if DEBUG
        case "who": show(.who(TalkRules.shared.places[1]))
        case "left": let t = Autopilot.left(); show(.talk(t)); t.start()
        case "talk": if let t = Autopilot.talk() { show(.talk(t)); t.start() }
        #endif
        default: if let s = Situations.shared[to] { play(s) } else { show(.page(to)) } }
    }
}
