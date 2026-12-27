import NepaliCore
import SwiftUI

@main
struct NepaliBhashaApp: App {
    @State private var store = Store()
    var body: some Scene { WindowGroup { Root().environment(store) } }
}

/// Which screen is showing. The app opens on the first visit, and after that on the scene that comes next.
struct Root: View {
    private enum Screen { case scene(Playing), ready, who(Place), talk(Talking), noticed, questions, home([Standing.Offer]), you, page(String) }
    @Environment(Store.self) private var store
    @State private var screen: Screen?
    @State private var chooser = Chooser()

    var body: some View {
        ZStack {
            Color("Night").ignoresSafeArea()
            switch screen {
            case nil: Color.clear
            case .scene(let p): SceneView(playing: p, leave: { p.leave(); home() }).id(p.id).transition(.comes)
            case .ready: GettingReady(on: { talk() }, back: home).transition(.comes)
            case .who(let p): ScrollView { Who(they: p.person == "buwa" ? "he" : "she") { k in store.family { $0.kin[p.person == "buwa" ? "father" : "mother"] = k }; talk(p) }.padding(22) }.foregroundStyle(Color.cream).tint(Color.cream).preferredColorScheme(.dark).transition(.comes)
            case .talk(let t): TalkingView(talking: t) { t.leave(); home() }.id(t.id).transition(.comes)
            case .noticed: Noticed { store.family.wish.asked.isEmpty ? show(.questions) : home() }.transition(.comes)
            case .questions: Questions { chooser.think(store.family); home() }.transition(.comes)
            case .home(let o): Home(offers: o, play: { play($0) }, talk: { Supplies.shared.state == .ready ? talk() : show(.ready) }, you: { show(.you) }).transition(.comes)
            case .you: You(again: { play(nil) }, done: { chooser.think(store.family); home() }).transition(.comes)
            case .page(let p): if p == "understood" { Understood() } else if p == "heard" { Heard().foregroundStyle(Color.cream) } else if p == "remembered" { Memories().foregroundStyle(Color.cream) } else if p == "quick" { Quick().foregroundStyle(Color.cream) } else { NavigationStack { Trial() } }
            }
        }
        .onChange(of: store.family.standing.speed) { if case .home = screen { home() } }
        .task { Task.detached(priority: .utility) { _ = Asker.isReady } // asking for Apple's model the first time can take a while, and the questions mustn't wait for it
            if screen == nil { Autopilot.start(store, go: go); if screen == nil { go(store.family.hasVisited || store.family.standing.n > 0 ? "home" : "visit") } } }
    }
    private func show(_ s: Screen) { Player.shared.stop(); screen = s }
    private func home() { store.updateWidget(); show(.home(chooser.offers(store.family))) }
    /// Nil is the first visit. The scenes after this one are thought about as soon as it's counted.
    private func play(_ s: Situation?) {
        let n = store.family.standing.n, p = Playing(store: store) { f in if f.standing.n > n { chooser.think(f) } }
        show(.scene(p)); Autopilot.play(p)
        p.start(s) { all in if s == nil { store.updateWidget(); show(.noticed) } else if all { store.updateWidget(); show(.you) } else { home() } }
    }
    /// Free talk, each time with the other one of the two.
    private func talk() {
        let all = TalkRules.shared.places, n = UserDefaults.standard.integer(forKey: "talks"); UserDefaults.standard.set(n + 1, forKey: "talks")
        let p = all[n % all.count]; if store.family.kin[p.person == "buwa" ? "father" : "mother"] == nil { show(.who(p)) } else { talk(p) } // never a word for someone that the learner didn't give
    }
    private func talk(_ p: Place) {
        let t = Talking(p, isNew: store.family.standing.rows().count < 5, kin: store.family.kin); show(.talk(t)); t.start()
    }
    private func go(_ to: String) {
        switch to { case "home": home(); case "visit": play(nil); case "you": show(.you); case "questions": show(.questions); case "noticed": show(.noticed); case "ready": show(.ready)
        #if DEBUG
        case "who": show(.who(TalkRules.shared.places[1]))
        case "talk": if let t = Autopilot.talk() { show(.talk(t)); t.start() }
        #endif
        default: if let s = Situations.shared[to] { play(s) } else { show(.page(to)) } }
    }
}
