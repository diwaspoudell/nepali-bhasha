import MetalKit
import NepaliCore
import SwiftUI

/// Draws the pictures. One of these keeps the loaded pictures, and each view on screen has a `Reel` that says what to show.
@MainActor final class FilmStock {
    static let shared = FilmStock()
    let device: MTLDevice, queue: MTLCommandQueue, pipeline: MTLRenderPipelineState
    private let loader: MTKTextureLoader
    private var pictures: [String: Picture] = [:], order: [String] = [], loading: [String: Task<Picture?, Never>] = [:]

    private init?() {
        guard let d = MTLCreateSystemDefaultDevice(), let q = d.makeCommandQueue(), let l = d.makeDefaultLibrary() else { return nil }
        let p = MTLRenderPipelineDescriptor(); p.vertexFunction = l.makeFunction(name: "filmCorner"); p.fragmentFunction = l.makeFunction(name: "film"); p.colorAttachments[0].pixelFormat = .bgra8Unorm
        guard let s = try? d.makeRenderPipelineState(descriptor: p) else { return nil }
        device = d; queue = q; pipeline = s; loader = MTKTextureLoader(device: d)
    }

    func ready(_ n: String) -> Picture? { pictures[n] }
    @discardableResult func load(_ n: String) async -> Picture? {
        if let p = pictures[n] { return p }
        if let t = loading[n] { return await t.value }
        guard let i = Picture.all[n], let u = Bundle.main.url(forResource: n, withExtension: "jpg") else { return nil }
        let loader = loader, how: [MTKTextureLoader.Option: Any] = [.SRGB: false, .origin: MTKTextureLoader.Origin.topLeft, .textureStorageMode: NSNumber(value: MTLStorageMode.private.rawValue)]
        // never the version that waits: it holds one of the few threads that async code shares, and with only one of them the app stood still
        let t = Task { @MainActor () -> Picture? in
            await withCheckedContinuation { (c: CheckedContinuation<Picture?, Never>) in
                loader.newTexture(URL: u, options: how) { @Sendable x, _ in c.resume(returning: x.map { Picture(info: i, texture: $0) }) }
            }
        }
        loading[n] = t; let p = await t.value; loading[n] = nil
        if let p { pictures[n] = p; order.append(n); while order.count > 16 { pictures[order.removeFirst()] = nil } }
        return p
    }
    func prepare(_ names: [String]) { Task { for n in names { await load(n) } } }
}

private struct Sheet { var fit = SIMD4<Float>(0, 0, 1, 1), size = SIMD4<Float>(1, 1, 1, 1), mouth = SIMD4<Float>.zero, mouthAt = SIMD4<Float>.zero, eyes = SIMD4<Float>.zero, eyesAt = SIMD4<Float>.zero, depth = SIMD4<Float>.zero }
private struct Look { var a = Sheet(), b = Sheet(), mix = SIMD4<Float>(0, 0, 0, 1), weather = SIMD4<Float>.zero, screen = SIMD4<Float>.zero, paper = SIMD4<Float>.zero, ink = SIMD4<Float>.zero, tone = SIMD4<Float>.zero }
private extension Sheet {
    init(_ i: Picture.Info, width: Float, height: Float, zoom: Float) {
        func box(_ b: [Float]?) -> (SIMD4<Float>, SIMD4<Float>) { b.map { ([$0[0], $0[1], $0[2], $0[3]], $0.count > 5 ? [$0[4], $0[5], 0, 0] : .zero) } ?? (.zero, .zero) }
        self.init(); fit = Picture.fit(i, width: width, height: height, zoom: zoom); size = [1 / i.size[0], 1 / i.size[2], i.size[0], i.size[1]]
        (mouth, mouthAt) = box(i.mouth); (eyes, eyesAt) = box(i.eyes); (depth, _) = box(i.depth)
    }
}
private func rgb(_ h: UInt32, _ w: Float = 1) -> SIMD4<Float> { [Float(h >> 16 & 255) / 255, Float(h >> 8 & 255) / 255, Float(h & 255) / 255, w] }

/// What one view shows, and how it moves from one picture to the next.
@MainActor final class Reel: NSObject, MTKViewDelegate {
    /// 0 to 1: how open the mouth is right now.
    var speaking: () -> Float = { 0 }
    var isStill = UIAccessibility.isReduceMotionEnabled { didSet { sync() } }
    private(set) var current = ""
    private var before = "", wanted = "", mixed: Float = 1, zoom: Float = 1, goal: Float = 1, mouth: Float = 0, lid: Float = 0, blinkAt = 2.0, last = 0.0
    private let began = CACurrentMediaTime()
    private weak var view: MTKView?

    /// Fades to a picture, and moves a little closer or further away.
    func look(_ name: String, zoom z: Double = 1) {
        goal = Float(z); wanted = name; if isStill { zoom = goal }
        guard name != current else { return redraw() }
        Task {
            guard await FilmStock.shared?.load(name) != nil, wanted == name, current != name else { return }
            before = current.isEmpty ? name : current; if current.isEmpty { zoom = goal }; current = name; mixed = isStill || before == name ? 1 : 0; redraw()
        }
    }
    func attach(_ v: MTKView) { view = v; v.delegate = self; sync() }
    private func sync() { guard let view else { return }; view.isPaused = isStill; view.enableSetNeedsDisplay = isStill; redraw() }
    private func redraw() { if isStill { view?.setNeedsDisplay() } }

    private func step(_ now: Double) {
        let d = Float(min(0.1, max(0, now - last))); last = now
        mixed = min(1, mixed + d / 0.5); zoom += (goal - zoom) * (1 - exp(-d * 1.6))
        let t = now - began; if t > blinkAt + 0.17 { blinkAt = t + .random(in: 1.8...5.6) }
        lid = t > blinkAt ? Float(sin(min(1, (t - blinkAt) / 0.17) * .pi)) : 0
        mouth += (speaking() - mouth) * min(1, d * 24)
    }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { redraw() }
    func draw(in view: MTKView) {
        let now = CACurrentMediaTime(); if !isStill { step(now) }
        guard let stock = FilmStock.shared, let b = stock.ready(current), let pass = view.currentRenderPassDescriptor, let screen = view.currentDrawable, let work = stock.queue.makeCommandBuffer(), let e = work.makeRenderCommandEncoder(descriptor: pass) else { return }
        let a = mixed < 1 ? stock.ready(before) ?? b : b, w = Float(view.drawableSize.width), h = Float(view.drawableSize.height), scale = Float(view.contentScaleFactor)
        var k = Look(); k.a = Sheet(a.info, width: w, height: h, zoom: zoom); k.b = Sheet(b.info, width: w, height: h, zoom: zoom)
        k.mix = [mixed < 1 ? mixed : 0, mouth, lid, 1]; k.screen = [w, h, isStill ? 0 : Float(now - began), 4 * scale]; k.weather = [0, 0, 0, isStill ? 0 : 1]
        k.paper = rgb(0x0E1416); k.ink = rgb(0xBFE0D6); k.tone = rgb(0x1A1416)
        e.setRenderPipelineState(stock.pipeline); e.setFragmentBytes(&k, length: MemoryLayout<Look>.stride, index: 0)
        e.setFragmentTexture(a.texture, index: 0); e.setFragmentTexture(b.texture, index: 1); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
        work.present(screen); work.commit()
    }
}

struct FilmView: UIViewRepresentable {
    let reel: Reel
    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: .zero, device: FilmStock.shared?.device)
        v.colorPixelFormat = .bgra8Unorm; v.preferredFramesPerSecond = Autopilot.isFast ? 8 : 30; v.isUserInteractionEnabled = false; v.isOpaque = true; v.clearColor = MTLClearColor(red: 0.05, green: 0.02, blue: 0.04, alpha: 1)
        v.contentScaleFactor = min(2, context.environment.displayScale); v.autoResizeDrawable = true; v.isAccessibilityElement = false
        reel.attach(v); return v
    }
    func updateUIView(_ v: MTKView, context: Context) {}
}
