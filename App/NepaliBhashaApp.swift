import NepaliCore
import SwiftUI

@main
struct NepaliBhashaApp: App {
    @State private var store = Store()
    var body: some Scene { WindowGroup { Root().environment(store) } }
}

/// Which screen is showing. The app opens on a family call, and between calls on `FamilyHome`. The first version's evenings are still there, behind it.
struct Root: View {
    private enum Screen { case call(Calling), family, arrival, scene(Night), after(Night), home, coming(String) }
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var phase
    @State private var screen: Screen?
    @State private var tab = "situations"

    var body: some View {
        ZStack {
            Color("Night").ignoresSafeArea()
            switch screen {
            case nil: Color.clear
            case .call(let c): CallScreen(call: c, leave: store.family.calls.isEmpty ? nil : { c.leave(); show(.family) }).id(c.id).transition(.opacity)
            case .family: FamilyHome(take: { call() }, earlier: { go("home") }).transition(.opacity)
            case .arrival: Arrival { go($0 ? "seat" : "taxi") }.transition(.opacity)
            case .scene(let n): SceneScreen(night: n) { n.leave(); show(store.learner.evenings.isEmpty && store.learner.isNew ? .arrival : .home) }.id(n.id).transition(.opacity)
            case .after(let n): Afterwards(night: n) { Player.shared.setting(nil); show(.home) }.transition(.opacity)
            case .coming(let part): Coming(part: part, go: go)
            case .home:
                TabView(selection: $tab) {
                    Tab("Situations", systemImage: "book.closed", value: "situations") { Situations(play: go) }
                    Tab("Your Nepali", systemImage: "chart.bar", value: "yours") { YourNepali() }
                    Tab("Lens", systemImage: "camera.viewfinder", value: "lens") { Lens() }
                    Tab("Rehearse", systemImage: "video", value: "rehearse") { Rehearse() }
                }.preferredColorScheme(.dark).transition(.opacity)
                .safeAreaInset(edge: .top) { HStack { Button { Player.shared.stop(); show(.family) } label: { Label("Back to your calls", systemImage: "chevron.left").font(.callout.weight(.semibold)).frame(minHeight: 44) }; Spacer() }.padding(.horizontal, 16).foregroundStyle(Color.cream).background(Color("Night")) }
            }
        }
        .onChange(of: phase) { _, p in if p == .active { Player.shared.wake() } }
        .task { if screen == nil { Autopilot.start(store, go: go) { call() }; if Autopilot.opens { store.family.calls.isEmpty ? call() : show(.family) } } }
    }
    private func show(_ s: Screen) { store.updateWidget(); withAnimation(.easeInOut(duration: 0.35)) { screen = s } }
    /// The next call. Straight on after another one, nothing is asked in between.
    private func call(isStraightOn: Bool = false) {
        let c = Calling(store: store, isStraightOn: isStraightOn); show(.call(c)); Autopilot.play(c)
        c.start { more in more ? call(isStraightOn: true) : show(.family) }
    }
    private func go(_ scene: String) {
        if scene == "home" { return show(.home) }
        if scene == "family" { return show(.family) }
        if scene == "arrival" { return show(.arrival) }
        if scene.hasPrefix("new-") { return show(.coming(scene)) }
        if ["yours", "lens", "rehearse"].contains(scene) { tab = scene; return show(.home) }
        let n = Night(scene, store: store); show(.scene(n)); Autopilot.play(n)
        n.start { scene == "seat" ? go("taxi") : show(.after(n)) }
    }
}

/// Single pages, for a test run to look at.
private struct Coming: View {
    let part: String, go: (String) -> Void
    var body: some View {
        switch part {
        case "new-questions": Questions { go("new-path") }
        case "new-understood": Understood()
        case "new-model": NavigationStack { Trial() }
        default: FamilyPath()
        }
    }
}
