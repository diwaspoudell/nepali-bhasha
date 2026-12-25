import AppIntents
import SwiftUI
import WidgetKit

@main struct NepaliWidgets: WidgetBundle { var body: some Widget { SayIt() } }

/// Asks for one line you've met. Say it, then tap to see if you had it.
struct SayIt: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SayIt", provider: Days()) { e in SayItView(ask: e.ask, isShown: e.isShown) }
            .configurationDisplayName("Say it").description("One line you've met, to say from memory.").supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
struct Day: TimelineEntry { let date: Date, ask: Glance.Ask?, isShown: Bool }
struct Days: TimelineProvider {
    private static let sample = Glance.Ask(cue: "Ask how much", ne: "कति?", ro: "kati?", due: 0)
    static func number(_ d: Date) -> Int { Int((d.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: d))) / 86400) }
    func placeholder(in: Context) -> Day { Day(date: .now, ask: Self.sample, isShown: false) }
    func getSnapshot(in c: Context, completion: @escaping (Day) -> Void) { completion(c.isPreview ? Day(date: .now, ask: Self.sample, isShown: false) : entry(.now)) }
    func getTimeline(in: Context, completion: @escaping (Timeline<Day>) -> Void) {
        let morning = Calendar.current.startOfDay(for: .now.addingTimeInterval(86400))
        completion(Timeline(entries: [entry(.now), entry(morning)], policy: .after(morning.addingTimeInterval(60))))
    }
    private func entry(_ d: Date) -> Day { let n = Self.number(d); return Day(date: d, ask: Glance.read().ask(on: n), isShown: ShowLine.shownDay == n) }
}
struct ShowLine: AppIntent {
    static let title: LocalizedStringResource = "Show the line"
    static let isDiscoverable = false
    static var shownDay: Int { UserDefaults(suiteName: Glance.group)?.integer(forKey: "shown") ?? 0 }
    func perform() async throws -> some IntentResult { UserDefaults(suiteName: Glance.group)?.set(Days.number(.now), forKey: "shown"); return .result() }
}
struct SayItView: View {
    let ask: Glance.Ask?, isShown: Bool
    @Environment(\.widgetFamily) private var family
    private var isSmall: Bool { family == .accessoryRectangular }
    var body: some View {
        VStack(alignment: .leading, spacing: isSmall ? 1 : 6) {
            if let ask {
                if !isSmall { Text(isShown ? "Did you have it?" : "Say it, then tap").font(.caption).opacity(0.8) }
                Text(ask.cue).font(isSmall ? .caption.weight(.semibold) : .headline).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if isShown {
                    Text(ask.ne).font(.custom("TiroDevaHindi-Regular", size: isSmall ? 19 : 25)).minimumScaleFactor(0.6).lineLimit(isSmall ? 1 : 2)
                    if !isSmall { Text(ask.ro).font(.caption).opacity(0.8) }
                } else { Button(intent: ShowLine()) { Capsule().frame(height: 3).frame(maxWidth: .infinity, minHeight: isSmall ? 20 : 40, alignment: .center).contentShape(.rect) }.buttonStyle(.plain).accessibilityLabel("Show the line") }
            } else { Text("Your lines will wait here after the first scene.").font(isSmall ? .caption : .callout) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).foregroundStyle(Color(red: 1, green: 0.95, blue: 0.9))
        .containerBackground(Color(red: 0.086, green: 0.02, blue: 0.043), for: .widget)
    }
}
