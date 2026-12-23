import CoreGraphics
import Vision

/// Reads hand signs from the front camera: raised fingers, and palms pressed together.
struct HandReader {
    typealias Joints = [VNHumanHandPoseObservation.JointName: CGPoint]
    struct Seen: Equatable { var fingers: Int?; var namaste = false }

    static func read(_ buffer: CVPixelBuffer, orientation: CGImagePropertyOrientation) -> Seen {
        let r = VNDetectHumanHandPoseRequest(); r.maximumHandCount = 2
        try? VNImageRequestHandler(cvPixelBuffer: buffer, orientation: orientation).perform([r])
        return read((r.results ?? []).map { o in ((try? o.recognizedPoints(.all)) ?? [:]).filter { $0.value.confidence > 0.35 }.mapValues { CGPoint(x: $0.location.x, y: $0.location.y) } })
    }
    static func read(_ hands: [Joints]) -> Seen {
        Seen(fingers: hands.count == 1 ? fingers(hands[0]) : nil, namaste: hands.count == 2 && palmsMeet(hands[0], hands[1]))
    }

    static func fingers(_ h: Joints) -> Int? {
        guard let w = h[.wrist], let little = h[.littleMCP] else { return nil }
        func d(_ a: CGPoint?, _ b: CGPoint) -> CGFloat { a.map { hypot($0.x - b.x, $0.y - b.y) } ?? 0 }
        var n = 0
        for (tip, pip) in [(h[.indexTip], h[.indexPIP]), (h[.middleTip], h[.middlePIP]), (h[.ringTip], h[.ringPIP]), (h[.littleTip], h[.littlePIP])] where tip != nil && pip != nil && d(tip, w) > d(pip, w) * 1.12 { n += 1 }
        if let t = h[.thumbTip], let ip = h[.thumbIP], d(t, little) > d(ip, little) * 1.12 { n += 1 }
        return n
    }
    /// Both hands upright, fingertips and wrists close together compared with the length of a hand.
    static func palmsMeet(_ a: Joints, _ b: Joints) -> Bool {
        guard let wa = a[.wrist], let wb = b[.wrist], let ta = a[.middleTip], let tb = b[.middleTip] else { return false }
        let size = max(hypot(ta.x - wa.x, ta.y - wa.y), hypot(tb.x - wb.x, tb.y - wb.y))
        guard size > 0.08, ta.y > wa.y, tb.y > wb.y else { return false }
        return hypot(ta.x - tb.x, ta.y - tb.y) < size * 0.35 && hypot(wa.x - wb.x, wa.y - wb.y) < size * 0.8
    }
}
