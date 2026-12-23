import SwiftUI

extension ShapeStyle where Self == Color {
    static var crimson: Color { Color("Crimson") }
    static var crimsonDeep: Color { Color("CrimsonDeep") }
    static var lake: Color { Color("Lake") }
    static var onLake: Color { Color("OnLake") }
    static var ink: Color { Color("Ink") }
    static var soft: Color { Color("Soft") }
    static var ground: Color { Color("Ground") }
    static var panel: Color { Color("Panel") }
    static var rule: Color { Color("Rule") }
    static var good: Color { Color("Good") }
    static var goodPanel: Color { Color("GoodPanel") }
    static var off: Color { Color("Off") }
    static var offPanel: Color { Color("OffPanel") }
    static var ridgePanel: Color { Color("RidgePanel") }
    static var peakLight: Color { Color("PeakLight") }
    static var peakDark: Color { Color("PeakDark") }
}

extension Font {
    /// Anek Devanagari carries both scripts, so Nepali and English sit on one line without clashing.
    static func anek(_ size: CGFloat, _ weight: Weight = .medium, relativeTo style: TextStyle = .body) -> Font {
        .custom("Anek Devanagari", size: size, relativeTo: style).weight(weight)
    }
}

struct BigButton: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.anek(19, .bold)).foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 56)
            .background(Color.crimson, in: .rect(cornerRadius: 18))
            .background(Color.crimsonDeep, in: .rect(cornerRadius: 18).offset(y: c.isPressed ? 1 : 5))
            .offset(y: c.isPressed ? 4 : 0)
            .sensoryFeedback(.impact(weight: .light), trigger: c.isPressed) { _, now in now }
    }
}
extension ButtonStyle where Self == BigButton { static var big: BigButton { BigButton() } }

struct QuietButton: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.anek(17, .semibold)).foregroundStyle(Color.lake).frame(maxWidth: .infinity, minHeight: 46).contentShape(.rect).opacity(c.isPressed ? 0.5 : 1)
    }
}
extension ButtonStyle where Self == QuietButton { static var quiet: QuietButton { QuietButton() } }

enum Mark { case plain, chosen, good, off }
struct OptionStyle: ButtonStyle {
    var mark = Mark.plain
    func makeBody(configuration c: Configuration) -> some View {
        let edge: Color = switch mark { case .plain: .clear; case .chosen: .lake; case .good: .good; case .off: .off }
        let fill: Color = switch mark { case .good: .goodPanel; case .off: .offPanel; default: .panel }
        c.label.font(.anek(18, .semibold)).foregroundStyle(Color.ink).multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading).padding(.horizontal, 18).padding(.vertical, 3)
            .background(fill, in: .rect(cornerRadius: 18)).overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(edge, lineWidth: 2.5) }
            .contentShape(.rect).opacity(c.isPressed ? 0.7 : 1)
    }
}
struct TileStyle: ButtonStyle {
    @Environment(\.isEnabled) private var on
    var faded = true
    func makeBody(configuration c: Configuration) -> some View {
        c.label.foregroundStyle(Color.ink).padding(.horizontal, 16).padding(.vertical, 6).frame(minHeight: 56)
            .background(Color.ground, in: .rect(cornerRadius: 15)).overlay { RoundedRectangle(cornerRadius: 15).strokeBorder(Color.rule, lineWidth: 2) }
            .background(Color.rule, in: .rect(cornerRadius: 15).offset(y: 3)).opacity(on || !faded ? 1 : 0.22).offset(y: c.isPressed ? 2 : 0)
    }
}

struct SpeakButton: View {
    let text: String
    var body: some View {
        Button { Voice.shared.say(text) } label: { Image(systemName: "speaker.wave.2.fill").font(.system(size: 17, weight: .semibold)).foregroundStyle(Color.onLake).frame(width: 44, height: 44).background(Color.lake, in: .circle) }
            .buttonStyle(.plain).accessibilityLabel("Listen")
            .contextMenu { Button("Slowly", systemImage: "tortoise") { Voice.shared.say(text, slow: true) } }
    }
}

/// A Nepali line with how it sounds under it, and the voice beside it.
struct NepaliLine: View {
    let ne: String; var ro: String?; var size: CGFloat = 36; var speaks = true
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ne).font(.anek(size, .bold, relativeTo: .title)).foregroundStyle(Color.ink).environment(\.locale, Locale(identifier: "ne")).fixedSize(horizontal: false, vertical: true)
                if let ro { Text(ro).font(.anek(17)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true) }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if speaks { SpeakButton(text: ne) }
        }
    }
}

struct RoundIcon: View {
    let name: String, label: String; let action: () -> Void
    var body: some View {
        Button(action: action) { Image(systemName: name).font(.system(size: 17, weight: .bold)).foregroundStyle(Color.ink).frame(width: 44, height: 44) }
            .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .circle).accessibilityLabel(label)
    }
}

/// The panel that slides up with what was right or what to change.
struct Feedback: View {
    let good: Bool, title: String; var text = "", button = "Continue"; let next: () -> Void
    @State private var up = false
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.anek(22, .bold)).foregroundStyle(good ? Color.good : Color.off)
            if !text.isEmpty { Text(text).font(.anek(17)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true) }
            Button(button, action: next).buttonStyle(.big).padding(.top, 2)
        }.padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 14).frame(maxWidth: .infinity, alignment: .leading)
            .background((good ? Color.goodPanel : .offPanel).ignoresSafeArea())
            .transition(.move(edge: .bottom)).sensoryFeedback(good ? .success : .warning, trigger: up).onAppear { up = true }
    }
}

/// Four peaks, one for each skill.
struct Ridge: View {
    let scores: [Double]
    var body: some View {
        Canvas { c, z in
            let k = z.width / 358, base = z.height - 2 * k
            for (i, s) in scores.enumerated().sorted(by: { $0.element > $1.element }) {
                let x = [48.0, 135, 222, 310][i] * k, h = min((26 + s * 1.22) * k, base - 4), y = base - h, w = 40 * k + h * 0.28
                func p(_ a: [(Double, Double)]) -> Path { Path { q in q.addLines(a.map { CGPoint(x: x + $0.0 * w, y: y + $0.1 * h) }); q.closeSubpath() } }
                c.fill(p([(-1, 1), (-0.42, 0.46), (-0.24, 0.4), (0, 0), (0.26, 0.42), (0.46, 0.5), (1, 1)]), with: .color(.peakDark))
                c.fill(p([(0, 0), (-0.24, 0.4), (-0.42, 0.46), (-1, 1), (-0.1, 1), (0.06, 0.62), (-0.06, 0.34)]), with: .color(.peakLight))
                if h > 62 * k { c.fill(p([(0, 0), (-0.24, 0.4), (-0.1, 0.32), (0, 0.42), (0.1, 0.3), (0.26, 0.42)]), with: .color(.white)) }
            }
        }
        .frame(height: max(70, 40 + (scores.max() ?? 0) * 1.25)).accessibilityHidden(true)
    }
}
struct RidgeCard: View {
    @Environment(AppModel.self) private var app
    var light = false
    var body: some View {
        VStack(spacing: 6) {
            Ridge(scores: Skill.allCases.map(app.score))
            HStack(spacing: 0) { ForEach(Skill.allCases) { s in VStack(spacing: 0) { Text(s.title).font(.anek(16, .bold)); Text(AppModel.level(app.score(s))).font(.anek(14)).opacity(0.8) }.frame(maxWidth: .infinity).accessibilityElement(children: .combine) } }.foregroundStyle(light ? .white : Color.ink)
        }
    }
}

/// Lines children up and wraps, for word tiles.
struct Wrap: Layout {
    var gap: CGFloat = 10
    func sizeThatFits(proposal p: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { place(subviews, p.width ?? 320).1 }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for (i, o) in place(subviews, b.width).0.enumerated() { subviews[i].place(at: CGPoint(x: b.minX + o.x, y: b.minY + o.y), proposal: .unspecified) } }
    private func place(_ s: Subviews, _ w: CGFloat) -> ([CGPoint], CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, out: [CGPoint] = []
        for v in s { let z = v.sizeThatFits(.unspecified); if x > 0, x + z.width > w { x = 0; y += row + gap; row = 0 }; out.append(CGPoint(x: x, y: y)); x += z.width + gap; row = max(row, z.height) }
        return (out, CGSize(width: w, height: y + row))
    }
}
struct Tile: View { let a: Course.Answer; var body: some View { VStack(spacing: 0) { Text(a.text).font(.anek(21, .bold)); if let r = a.ro { Text(r).font(.anek(15)).foregroundStyle(Color.soft) } } } }

/// Tap tiles into order.
struct OrderTiles: View {
    let tiles: [Course.Answer]; @Binding var picked: [Int]; let locked: Bool
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(spacing: 10) {
                Wrap { ForEach(picked, id: \.self) { i in Button { picked.removeAll { $0 == i } } label: { Tile(a: tiles[i]) }.buttonStyle(TileStyle(faded: false)) } }.frame(minHeight: 62, alignment: .topLeading)
                Rectangle().fill(Color.rule).frame(height: 3)
            }
            Wrap { ForEach(tiles.indices, id: \.self) { i in Button { picked.append(i) } label: { Tile(a: tiles[i]) }.buttonStyle(TileStyle()).disabled(picked.contains(i)) } }
        }.disabled(locked).animation(.snappy(duration: 0.2), value: picked)
    }
}
