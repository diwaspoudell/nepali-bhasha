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

    /// A picture printed in two inks, as a still image: a cover. Covers scroll and sit under the tab bar, so they aren't live views.
    func printed(_ n: String, _ inks: Inks, dot: Float, width: Int, height: Int, scale: Float) async -> UIImage? {
        guard width > 0, height > 0, let p = await load(n), let work = queue.makeCommandBuffer() else { return nil }
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width, height: height, mipmapped: false); d.usage = .renderTarget; d.storageMode = .private
        // drawn on the GPU's side and copied out, since not every simulator can share a texture
        let row = (width * 4 + 255) / 256 * 256
        guard let t = device.makeTexture(descriptor: d), let out = device.makeBuffer(length: row * height, options: .storageModeShared) else { return nil }
        let pass = MTLRenderPassDescriptor(); pass.colorAttachments[0].texture = t; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].storeAction = .store
        guard let e = work.makeRenderCommandEncoder(descriptor: pass) else { return nil }
        var k = Look(); k.a = Sheet(p.info, width: Float(width), height: Float(height), zoom: 1); k.b = k.a
        k.mix = .zero; k.screen = [Float(width), Float(height), 0, dot * scale]; k.paper = rgb(inks.paper, 1); k.ink = rgb(inks.ink); k.tone = rgb(0x1A1416)
        e.setRenderPipelineState(pipeline); e.setFragmentBytes(&k, length: MemoryLayout<Look>.stride, index: 0)
        e.setFragmentTexture(p.texture, index: 0); e.setFragmentTexture(p.texture, index: 1); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
        guard let copy = work.makeBlitCommandEncoder() else { return nil }
        copy.copy(from: t, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(x: 0, y: 0, z: 0), sourceSize: MTLSize(width: width, height: height, depth: 1), to: out, destinationOffset: 0, destinationBytesPerRow: row, destinationBytesPerImage: row * height)
        copy.endEncoding()
        await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in work.addCompletedHandler { @Sendable _ in c.resume() }; work.commit() }
        guard let data = CGDataProvider(data: Data(bytes: out.contents(), count: row * height) as CFData) else { return nil }
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: row, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info, provider: data, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
            .map { UIImage(cgImage: $0, scale: CGFloat(scale), orientation: .up) }
    }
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

/// What one view shows, and how it moves from one thing to the next.
@MainActor final class Reel: NSObject, MTKViewDelegate {
    private(set) var place: Place?, pose = Pose.wait
    /// 0 to 1: how open the mouth is right now.
    var speaking: () -> Float = { 0 }
    var isStill = UIAccessibility.isReduceMotionEnabled { didSet { sync() } }
    private var current = "", before = "", wanted = "", mixed: Float = 1, print: Float = 0, inks = Inks.street, gone = false
    private var zoom: Float = 1, light: Float = 1, mouth: Float = 0, lid: Float = 0, blinkAt = 2.0, last = 0.0, dot: Float = 4
    private let began = CACurrentMediaTime()
    private weak var view: MTKView?

    /// Cuts to a place. The picture arrives as print and turns real.
    func cut(to p: Place, _ how: Pose? = nil, gone g: Bool = false) { place = p; gone = g; show(how ?? p.resting, fresh: true); FilmStock.shared?.prepare(p.pictures) }
    func turn(_ how: Pose, gone g: Bool = false) { gone = g; show(how, fresh: false) }
    /// Fades to another place, already real. The first picture of all simply stands there.
    func fade(to p: Place, _ how: Pose? = nil) { place = p; gone = false; inks = p.inks; print = 1; show(how ?? p.resting, fresh: false); print = 1 }
    func photo(_ name: String) { isStill = true; wanted = name; Task { if await FilmStock.shared?.load(name) != nil, wanted == name { current = name; before = name; print = 1; redraw() } } }

    private func show(_ how: Pose, fresh: Bool) {
        guard let place else { return }
        pose = how; let n = place.picture(how); wanted = n
        Task {
            guard await FilmStock.shared?.load(n) != nil, wanted == n, fresh || current != n else { return }
            if fresh || current.isEmpty { inks = place.inks; before = n; current = n; mixed = 1; print = isStill || !fresh ? 1 : 0; zoom = goalZoom; light = goalLight } else { before = current; current = n; mixed = isStill ? 1 : 0 }
            if isStill { zoom = goalZoom; light = goalLight }
            redraw()
        }
    }
    private var goalZoom: Float { ([.lean: 1.09, .open: 1.03, .call: 1.02, .serve: 1.03, .glad: 1.03][pose] ?? 1) * (place == .kitchen ? 1.13 : isOnLine ? ([.rest: 1.15, .ask: 1.2, .glad: 1.18, .laugh: 1.2, .ear: 1.14][pose] ?? 1.15) : 1) }
    private var isOnLine: Bool { if case .line = place { true } else { false } }
    private var goalLight: Float { gone ? 0.16 : 1 }

    func attach(_ v: MTKView) { view = v; v.delegate = self; sync() }
    private func sync() { guard let view else { return }; view.isPaused = isStill; view.enableSetNeedsDisplay = isStill; redraw() }
    private func redraw() { if isStill { view?.setNeedsDisplay() } }

    private func step(_ now: Double) {
        let d = Float(min(0.1, max(0, now - last))); last = now
        mixed = min(1, mixed + d / 0.28); print = min(1, print + d / 1.7)
        let e = 1 - exp(-d * 3); zoom += (goalZoom - zoom) * e; light += (goalLight - light) * e * 0.7
        let t = now - began; if t > blinkAt + 0.17 { blinkAt = t + .random(in: 1.8...5.6) }
        lid = t > blinkAt ? Float(sin(min(1, (t - blinkAt) / 0.17) * .pi)) : 0
        // wide open, she looks alarmed when she asks something
        mouth += (speaking() * (current == "k-ask" ? 0.6 : 1) - mouth) * min(1, d * 24)
    }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { redraw() }
    func draw(in view: MTKView) {
        let now = CACurrentMediaTime(); if !isStill { step(now) }
        guard let stock = FilmStock.shared, let b = stock.ready(current), let pass = view.currentRenderPassDescriptor, let screen = view.currentDrawable, let work = stock.queue.makeCommandBuffer(), let e = work.makeRenderCommandEncoder(descriptor: pass) else { return }
        let a = mixed < 1 ? stock.ready(before) ?? b : b, w = Float(view.drawableSize.width), h = Float(view.drawableSize.height), scale = Float(view.contentScaleFactor)
        var k = Look(); k.a = Sheet(a.info, width: w, height: h, zoom: zoom); k.b = Sheet(b.info, width: w, height: h, zoom: zoom)
        k.mix = [mixed < 1 ? mixed : 0, mouth, lid, print]; k.screen = [w, h, isStill ? 0 : Float(now - began), dot * scale]
        let wet = switch place { case .street, .arrive: true; default: false }, warm = place == .kitchen || place == .house
        k.weather = [wet ? 1 : 0, place == .kitchen ? 1 : 0, place == nil ? 0 : warm ? 0.5 : 1, isStill ? 0 : 1]
        k.paper = rgb(inks.paper, light); k.ink = rgb(inks.ink); k.tone = rgb(place == nil ? 0x1A1416 : inks.tone)
        e.setRenderPipelineState(stock.pipeline); e.setFragmentBytes(&k, length: MemoryLayout<Look>.stride, index: 0)
        e.setFragmentTexture(a.texture, index: 0); e.setFragmentTexture(b.texture, index: 1); e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
        work.present(screen); work.commit()
    }
}

struct FilmView: UIViewRepresentable {
    let reel: Reel
    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: .zero, device: FilmStock.shared?.device)
        v.colorPixelFormat = .bgra8Unorm; v.preferredFramesPerSecond = 30; v.isUserInteractionEnabled = false; v.isOpaque = true; v.clearColor = MTLClearColor(red: 0.05, green: 0.02, blue: 0.04, alpha: 1)
        v.contentScaleFactor = min(2, context.environment.displayScale); v.autoResizeDrawable = true; v.isAccessibilityElement = false
        reel.attach(v); return v
    }
    func updateUIView(_ v: MTKView, context: Context) {}
}

/// A cover: one situation, one word, two inks.
struct CoverView: View {
    let cover: Cover, size: CGFloat, tall: CGFloat, corner: CGFloat
    @State private var picture: UIImage?
    @State private var room = CGSize.zero
    private var inks: Inks { Inks.covers[cover.id] ?? .street }
    var body: some View {
        Color(hex: inks.paper).frame(maxWidth: .infinity).frame(height: tall)
            .overlay { if let picture { Image(uiImage: picture).resizable().transition(.opacity) } }
            .overlay(LinearGradient(stops: [.init(color: .clear, location: 0.45), .init(color: Color(hex: 0x0C0508).opacity(0.86), location: 0.9)], startPoint: .top, endPoint: .bottom))
            .overlay(alignment: .bottom) { Text(cover.word).font(.nepali(size * (cover.word.utf16.count > 6 ? 0.72 : 1))).foregroundStyle(Color.cream).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 8).padding(.bottom, size * 0.08) }
            .clipShape(.rect(cornerRadius: corner))
            .onGeometryChange(for: CGSize.self) { $0.size } action: { room = $0 }
            .task(id: room) {
                let n = ["taxi": "a-open", "dinner": "k-glad"][cover.id] ?? "c-" + cover.id
                let p = await FilmStock.shared?.printed(n, inks, dot: size > 70 ? 3.2 : 2.3, width: Int(room.width * 2), height: Int(room.height * 2), scale: 2)
                if let p, !Task.isCancelled { withAnimation(.easeOut(duration: 0.3)) { picture = p } }
            }
            .accessibilityHidden(true)
    }
}
