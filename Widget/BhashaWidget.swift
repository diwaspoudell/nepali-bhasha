import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry { let date: Date; let word: Course.Word }
struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { DayEntry(date: .now, word: Course.shared.word(on: .now)) }
    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) { completion(placeholder(in: context)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let today = Calendar.current.startOfDay(for: .now)
        let days = (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }.map { DayEntry(date: $0, word: Course.shared.word(on: $0)) }
        completion(Timeline(entries: days, policy: .atEnd))
    }
}
struct DayView: View {
    @Environment(\.widgetFamily) private var family
    let e: DayEntry
    var body: some View {
        switch family {
        case .accessoryInline: Text("\(e.word.ne) \(e.word.en)")
        case .accessoryRectangular: VStack(alignment: .leading, spacing: 0) { Text(e.word.ne).font(.system(size: 22, weight: .bold)); Text("\(e.word.ro): \(e.word.en)").font(.system(size: 13)).minimumScaleFactor(0.7).lineLimit(1) }.frame(maxWidth: .infinity, alignment: .leading).containerBackground(.clear, for: .widget)
        default:
            VStack(alignment: .leading, spacing: 0) {
                Text("Word for today").font(.system(size: 13, weight: .medium)).opacity(0.8)
                Spacer(minLength: 0)
                Text(e.word.ne).font(.system(size: 38, weight: .bold)).minimumScaleFactor(0.6).lineLimit(1)
                Text(e.word.ro).font(.system(size: 17, weight: .medium)); Text(e.word.en).font(.system(size: 15)).opacity(0.85).lineLimit(1).minimumScaleFactor(0.8)
                if family == .systemMedium, let x = e.word.example { Text("\(x.ne)  \(x.en)").font(.system(size: 15, weight: .medium)).padding(.top, 6).lineLimit(1).minimumScaleFactor(0.7) }
            }.foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { ZStack(alignment: .bottom) { Color(red: 0.09, green: 0.2, blue: 0.6); GeometryReader { g in Path { p in let w = g.size.width, h = g.size.height; p.addLines([CGPoint(x: w * 0.42, y: h), CGPoint(x: w * 0.7, y: h * 0.42), CGPoint(x: w * 0.8, y: h * 0.6), CGPoint(x: w * 0.88, y: h * 0.52), CGPoint(x: w * 1.2, y: h)]); p.closeSubpath() }.fill(Color(red: 0.29, green: 0.35, blue: 0.72).opacity(0.7)) } } }
        }
    }
}
@main
struct BhashaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "word", provider: DayProvider()) { DayView(e: $0) }.configurationDisplayName("Word for today").description("One Nepali word a day.").supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}
