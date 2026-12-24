import CoreVideo
import NepaliCore
import Vision

/// Names what the camera is pointed at. Vision labels the picture on the iPhone, and only labels
/// with a word in the checked list are shown.
enum Spotter {
    static func name(_ frame: CVPixelBuffer) async -> Sight? {
        guard let found = try? await ClassifyImageRequest().perform(on: frame, orientation: .right) else { return nil }
        return Sight.named(found.map { (id: $0.identifier, confidence: $0.confidence) })
    }
}
