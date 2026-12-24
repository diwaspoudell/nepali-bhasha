import CoreText
import NepaliCore
import SwiftUI

extension Color {
    init(hex h: UInt32) { self.init(.sRGB, red: Double(h >> 16 & 255) / 255, green: Double(h >> 8 & 255) / 255, blue: Double(h & 255) / 255) }
    static let cream = Color(hex: 0xFFF3E6)
}
extension Font {
    /// The one Nepali typeface, Tiro Devanagari Hindi. It grows with the reader's text size.
    static func nepali(_ size: CGFloat, relativeTo s: Font.TextStyle = .title) -> Font { .custom("TiroDevaHindi-Regular", size: size, relativeTo: s) }
}

/// Nepali letters hang from a line. This is how far that line is above the baseline, as a share of the type size.
enum Headline {
    static let rise: CGFloat = {
        let f = CTFontCreateWithName("TiroDevaHindi-Regular" as CFString, 1000, nil); var c = Array("क".utf16), g = [CGGlyph](repeating: 0, count: 1)
        guard CTFontGetGlyphsForCharacters(f, &c, &g, 1) else { return 0.6 }
        return CTFontGetBoundingRectsForGlyphs(f, .horizontal, g, nil, 1).maxY / 1000 - 0.022
    }()
}
private struct HangGuide: AlignmentID { static func defaultValue(in d: ViewDimensions) -> CGFloat { d[VerticalAlignment.center] } }
extension VerticalAlignment { static let headline = VerticalAlignment(HangGuide.self) }

/// The line a Nepali word hangs from. It trembles while you speak.
struct HangingLine: View {
    var level = 0.0
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: level < 0.01 || still)) { t in
            Canvas { c, s in
                let time = t.date.timeIntervalSinceReferenceDate * 11
                var p = Path(); var x = 0.0
                while x <= s.width {
                    let swell = sin(x / s.width * .pi), a = sin(x * 0.09 + time) * 0.6, b = sin(x * 0.21 - time * 1.7) * 0.4
                    let pt = CGPoint(x: x, y: s.height / 2 + swell * level * (a + b) * s.height * 0.46)
                    if x == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
                    x += 3
                }
                c.stroke(p, with: .foreground, lineWidth: 3.5)
            }
        }
        .frame(height: 30).accessibilityHidden(true)
    }
}

/// Tiles in rows that fill the width, none wider than half.
struct TileRows: Layout {
    var gap: CGFloat = 8
    private func rows(_ width: CGFloat, _ s: Subviews) -> [[(Int, CGFloat)]] {
        var out: [[(Int, CGFloat)]] = [[]], used: CGFloat = 0
        for i in s.indices {
            let w = min(width / 2 - gap / 2, max(66, s[i].sizeThatFits(.unspecified).width))
            if used + w > width + 0.5, !out[out.count - 1].isEmpty { out.append([]); used = 0 }
            out[out.count - 1].append((i, w)); used += w + gap
        }
        return out.map { r in let spare = max(0, width - r.reduce(0) { $0 + $1.1 } - gap * CGFloat(r.count - 1)) / CGFloat(max(1, r.count)); return r.map { ($0.0, min(width / 2 - gap / 2, $0.1 + spare)) } }
    }
    private func high(_ r: [(Int, CGFloat)], _ s: Subviews) -> CGFloat { r.map { s[$0.0].sizeThatFits(ProposedViewSize(width: $0.1, height: nil)).height }.max() ?? 0 }
    func sizeThatFits(proposal p: ProposedViewSize, subviews s: Subviews, cache: inout ()) -> CGSize {
        let w = p.width ?? 360, r = rows(w, s); return CGSize(width: w, height: r.reduce(0) { $0 + high($1, s) } + gap * CGFloat(max(0, r.count - 1)))
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews s: Subviews, cache: inout ()) {
        var y = b.minY
        for r in rows(b.width, s) { let h = high(r, s); var x = b.minX; for (i, w) in r { s[i].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: w, height: h)); x += w + gap }; y += h + gap }
    }
}

struct BigButton: ButtonStyle {
    var quiet = false
    func makeBody(configuration c: Configuration) -> some View {
        c.label.font(.body.weight(.semibold)).multilineTextAlignment(.center).padding(.horizontal, 20).padding(.vertical, 12).frame(maxWidth: .infinity, minHeight: 54)
            .foregroundStyle(quiet ? Color.cream : Color(hex: 0x16050B))
            .background(quiet ? AnyShapeStyle(.white.opacity(0.14)) : AnyShapeStyle(Color.cream), in: .capsule)
            .overlay { if quiet { Capsule().strokeBorder(Color.cream.opacity(0.4)) } }
            .opacity(c.isPressed ? 0.7 : 1).contentShape(.capsule)
    }
}

extension String {
    /// English with Nepali words in it, each in its own typeface.
    func mixed(nepali size: CGFloat) -> AttributedString {
        var out = AttributedString(), run = "", isNepali = false
        func add() { guard !run.isEmpty else { return }; var a = AttributedString(run); if isNepali { a.font = .nepali(size, relativeTo: .body) }; out += a; run = "" }
        for c in self { let n = c.unicodeScalars.contains { (0x900...0x97F).contains($0.value) }; if n != isNepali { add(); isNepali = n }; run.append(c) }
        add(); return out
    }
}
