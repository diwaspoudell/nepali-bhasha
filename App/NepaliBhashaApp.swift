import SwiftUI

@main
struct NepaliBhashaApp: App {
    @State private var app = AppModel()
    var body: some Scene {
        WindowGroup {
            RootView().environment(app).tint(.accentColor)
                .onAppear { Launch.apply(to: app) }
                .onReceive(NotificationCenter.default.publisher(for: .openHelp)) { _ in if app.progress.started { app.cover = .help } }
        }
    }
}
extension Notification.Name { static let openHelp = Notification.Name("openHelp") }

/// `-screen lesson` and the like open a screen directly, for screenshots in tests.
enum Launch {
    static var round: Int { UserDefaults.standard.integer(forKey: "round") }
    @MainActor static func apply(to app: AppModel) {
        #if DEBUG
        guard let s = UserDefaults.standard.string(forKey: "screen") else { return }
        var p = Progress(); p.started = !["welcome", "reason", "check", "ridge"].contains(s)
        if s != "welcome", s != "reason", s != "check" { p.scores = ["script": 6, "words": 44, "grammar": 24, "respect": 64] }
        app.progress = p; app.cover = nil
        switch s {
        case "welcome": app.phase = .welcome
        case "reason": app.phase = .reason
        case "check": app.phase = .check
        case "ridge": app.phase = .ridge
        default:
            app.phase = .home
            app.tab = switch s { case "practice": .practice; case "words": .words; case "people": .talk; default: .trail }
            if let c = AppModel.Cover(rawValue: s) { app.cover = c }
        }
        #endif
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var app
    @State private var voice = Voice.shared
    var body: some View {
        @Bindable var app = app
        Group {
            switch app.phase {
            case .welcome: WelcomeView()
            case .reason: ReasonView()
            case .check: CheckView()
            case .ridge: RidgeView()
            case .home: HomeView()
            }
        }
        .animation(.smooth, value: app.phase)
        .fullScreenCover(item: $app.cover) { c in
            Group {
                switch c {
                case .lesson: LessonView()
                case .talk: TalkView()
                case .hunt: HuntView()
                case .hands: HandsView()
                case .write: WriteView()
                case .diary: DiaryView()
                case .help: HelpView()
                }
            }.environment(app)
        }
        .alert("No Nepali voice", isPresented: Binding { voice.notice != nil } set: { if !$0 { voice.notice = nil } }) { Button("OK") {} } message: { Text(voice.notice ?? "") }
    }
}

struct HomeView: View {
    @Environment(AppModel.self) private var app
    var body: some View {
        @Bindable var app = app
        TabView(selection: $app.tab) {
            SwiftUI.Tab("Trail", systemImage: "mountain.2.fill", value: AppModel.Tab.trail) { TrailView() }
            SwiftUI.Tab("Practise", systemImage: "camera.fill", value: AppModel.Tab.practice) { PracticeView() }
            SwiftUI.Tab("Words", systemImage: "character.book.closed.fill", value: AppModel.Tab.words) { WordsView() }
            SwiftUI.Tab("Talk", systemImage: "bubble.left.and.bubble.right.fill", value: AppModel.Tab.talk) { PeopleView() }
        }
    }
}
