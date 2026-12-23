import UIKit

/// Compares the finger's path with the letter: enough of the letter covered, not too much outside it.
enum LetterJudge {
    static func font(_ size: CGFloat) -> UIFont {
        let d = UIFontDescriptor(fontAttributes: [.family: "Anek Devanagari", .traits: [UIFontDescriptor.TraitKey.weight: UIFont.Weight.semibold]])
        return UIFont(descriptor: d, size: size)
    }
    /// Points are in a unit square; the letter is drawn to fill it.
    static func covered(_ letter: String, strokes: [[CGPoint]]) -> (inside: Double, outside: Double) {
        let n = 160, g = mask(n) { draw(letter, in: CGRect(x: 0, y: 0, width: n, height: n)) }
        let s = mask(n) {
            let p = UIBezierPath(); p.lineWidth = CGFloat(n) * 0.085; p.lineCapStyle = .round; p.lineJoinStyle = .round
            for st in strokes where !st.isEmpty { p.move(to: st[0] * CGFloat(n)); for q in st { p.addLine(to: q * CGFloat(n)) } }
            UIColor.black.setStroke(); p.stroke()
        }
        var ink = 0, hit = 0, out = 0, all = 0
        for i in g.indices { if g[i] > 90 { ink += 1; if s[i] > 90 { hit += 1 } }; if s[i] > 90 { all += 1; if g[i] < 40 { out += 1 } } }
        return (Double(hit) / Double(max(1, ink)), Double(out) / Double(max(1, all)))
    }
    static func isGood(_ letter: String, strokes: [[CGPoint]]) -> Bool { let r = covered(letter, strokes: strokes); return r.inside > 0.72 && r.outside < 0.5 }

    static func draw(_ letter: String, in r: CGRect, color: UIColor = .black) {
        let a: [NSAttributedString.Key: Any] = [.font: font(r.height * 0.82), .foregroundColor: color], z = (letter as NSString).size(withAttributes: a)
        (letter as NSString).draw(at: CGPoint(x: r.midX - z.width / 2, y: r.midY - z.height / 2), withAttributes: a)
    }
    private static func mask(_ n: Int, _ body: () -> Void) -> [UInt8] {
        var px = [UInt8](repeating: 0, count: n * n)
        px.withUnsafeMutableBytes { b in
            guard let c = CGContext(data: b.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return }
            c.translateBy(x: 0, y: CGFloat(n)); c.scaleBy(x: 1, y: -1)
            UIGraphicsPushContext(c); body(); UIGraphicsPopContext()
        }
        return px
    }
}
func * (p: CGPoint, k: CGFloat) -> CGPoint { CGPoint(x: p.x * k, y: p.y * k) }
