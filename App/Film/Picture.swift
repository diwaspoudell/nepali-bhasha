import MetalKit
import NepaliCore

/// One picture of the film: a photo with a strip below it that holds the speaking mouth, the closed eyes and the depth.
struct Picture: @unchecked Sendable {
    struct Info: Decodable, Sendable { var size: [Float], mouth: [Float]?, eyes: [Float]?, depth: [Float]?, focus: [Float]? }
    let info: Info, texture: MTLTexture

    static let all: [String: Info] = {
        guard let u = Bundle.main.url(forResource: "film", withExtension: "json"), let d = try? Data(contentsOf: u) else { return [:] }
        return (try? JSONDecoder().decode([String: Info].self, from: d)) ?? [:]
    }()

    /// Covers the window with the picture and keeps its focus in view: where it starts, and how much of it shows.
    static func fit(_ i: Info, width: Float, height: Float, zoom: Float = 1) -> SIMD4<Float> {
        let a = width / height, b = i.size[0] / i.size[1], w = (a > b ? 1 : a / b) / zoom, h = (a > b ? b / a : 1) / zoom, f = i.focus ?? [0.6, 0.4]
        let y = f.count > 2 ? f[2] : f[1] - h * 0.42
        return [max(0, min(1 - w, f[0] - w * 0.56)), max(0, min(1 - h, y)), w, h]
    }
}
