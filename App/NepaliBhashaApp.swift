import NepaliCore
import SwiftUI

@main
struct NepaliBhashaApp: App {
    @State private var store = Store()
    var body: some Scene { WindowGroup { Root().environment(store) } }
}

/// Which screen is showing: the arrival, a scene, how it went, or the pages between evenings.
struct Root: View {
    private enum Screen { case arrival, scene(Night), after(Night), home, coming(String) }
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var phase
    @State private var screen: Screen?
    @State private var tab = "situations"

    var body: some View {
        ZStack {
            Color("Night").ignoresSafeArea()
            switch screen {
            case nil: Color.clear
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
            }
        }
        .onChange(of: phase) { _, p in if p == .active { Player.shared.wake() } }
        .task { if screen == nil { screen = store.learner.isNew && store.learner.evenings.isEmpty ? .arrival : .home; Autopilot.start(store, go: go) } }
    }
    private func show(_ s: Screen) { store.updateWidget(); withAnimation(.easeInOut(duration: 0.35)) { screen = s } }
    private func go(_ scene: String) {
        if scene == "home" { return show(.home) }
        if scene.hasPrefix("new-") { return show(.coming(scene)) }
        if ["yours", "lens", "rehearse"].contains(scene) { tab = scene; return show(.home) }
        let n = Night(scene, store: store); show(.scene(n)); Autopilot.play(n)
        n.start { scene == "seat" ? go("taxi") : show(.after(n)) }
    }
}

/// The new start while it's being made. Only a test run opens these. The home screen comes once the owner has agreed to the mockup.
private struct Coming: View {
    let part: String, go: (String) -> Void
    var body: some View {
        switch part {
        case "new-questions": Questions { go("new-path") }
        case "new-words": Questions(asChoices: false) { go("new-path") }
        case "new-understood": Understood()
        case "new-model": NavigationStack { Trial() }
        default: FamilyPath()
        }
    }
}
