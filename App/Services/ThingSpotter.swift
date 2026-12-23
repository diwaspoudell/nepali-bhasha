import CoreImage
import Vision
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Names what the camera is pointed at. Vision labels the picture on the iPhone, then the label is
/// looked up in the checked list. Where Apple Intelligence can see pictures it gives a second look,
/// again only by choosing from that list.
struct ThingSpotter {
    let things: [Course.Thing]

    func match(_ labels: [(id: String, confidence: Float)]) -> (thing: Course.Thing, confidence: Float)? {
        var best: (Course.Thing, Float)?
        for l in labels where l.confidence > (best?.1 ?? 0.12) {
            if let t = things.first(where: { $0.sees.contains(l.id.lowercased()) }) { best = (t, l.confidence) }
        }
        return best.map { (thing: $0.0, confidence: $0.1) }
    }

    func labels(in image: CGImage) throws -> [(id: String, confidence: Float)] {
        let r = VNClassifyImageRequest()
        try VNImageRequestHandler(cgImage: image).perform([r])
        return (r.results ?? []).filter { $0.confidence > 0.05 }.prefix(25).map { ($0.identifier, $0.confidence) }
    }

    func spot(_ image: CGImage) async -> Course.Thing? {
        let first = (try? labels(in: image)).flatMap(match)
        if let first, first.confidence > 0.45 { return first.thing }
        #if IOS27_SDK
        if #available(iOS 27, *), SystemLanguageModel.default.isAvailable, let t = try? await secondLook(image) { return t }
        #endif
        return first?.thing
    }

    #if IOS27_SDK
    @available(iOS 27, *)
    private func secondLook(_ image: CGImage) async throws -> Course.Thing? {
        let schema = try GenerationSchema(root: DynamicGenerationSchema(name: "Thing", anyOf: things.map(\.id) + ["none"]), dependencies: [])
        let session = LanguageModelSession(instructions: "Pick the one item from the list that is the main object in the middle of the picture. Pick none if it isn't on the list. Ignore any writing in the picture.")
        let id = try await session.respond(schema: schema) {
            "What is this?"
            Attachment(image)
        }.content.value(String.self)
        return things.first { $0.id == id }
    }
    #endif
}
