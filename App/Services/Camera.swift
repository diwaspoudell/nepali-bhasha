import AVFoundation
import Observation
import SwiftUI

/// What the page wants the camera for.
enum CameraUse: Sendable { case lens, film }
enum CameraTrouble: Error { case none, refused, busy }

/// The slow part of a camera, away from the screen. Each step is awaited, and Camera never asks for two at once.
protocol CameraWork: Sendable {
    func mayUse(_ u: CameraUse) async -> Bool
    func open(_ u: CameraUse, onFrame: (@Sendable (CVPixelBuffer) -> Void)?) async throws(CameraTrouble)
    func close() async
}

/// The back camera for naming things, the front one for filming a rehearsal.
///
/// The page says what it wants with start and stop, as often and as fast as it likes. One loop makes it so, step after step,
/// and always ends on the last wish. Nothing here waits for the camera on the main thread: that froze the app on a real iPhone.
@MainActor @Observable
final class Camera {
    enum State: Equatable { case off, running, unavailable(String) }
    private(set) var state = State.off
    private(set) var isFilming = false
    // made only when the camera starts: SwiftUI builds a Camera each time a page is drawn, and a session is slow to make
    @ObservationIgnored private lazy var work: any CameraWork = make()
    private let make: @Sendable () -> any CameraWork
    private let patience: Duration
    @ObservationIgnored private var wish: CameraUse?
    @ObservationIgnored private var onFrame: (@Sendable (CVPixelBuffer) -> Void)?
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var isOpen = false
    @ObservationIgnored private weak var preview: AVCaptureVideoPreviewLayer?
    @ObservationIgnored private var filming = 0

    init(patience: Duration = .seconds(8), work: @escaping @Sendable () -> any CameraWork = { CameraRig() }) { self.patience = patience; make = work }

    /// Returns when the camera runs, can't, or isn't wanted any more.
    func start(film: Bool, onFrame f: (@Sendable (CVPixelBuffer) -> Void)? = nil) async {
        wish = film ? .film : .lens; onFrame = f; if case .unavailable = state { state = .off }
        await settle().value
    }
    /// The picture goes at once. The camera itself is switched off behind it.
    func stop() {
        wish = nil; preview?.session = nil; if state == .running { state = .off }
        guard loop != nil || isOpen else { return }
        _ = settle()
    }

    private func settle() -> Task<Void, Never> {
        if let loop { return loop }
        let t = Task { while await step() || (wish != nil) != isOpen {}; loop = nil }
        loop = t; return t
    }
    /// One step towards the wish. False when there's nothing left to do.
    private func step() async -> Bool {
        if let use = wish, !isOpen {
            guard await work.mayUse(use) else { if wish != nil { fail("Turn on the camera for Nepali Teacher in Settings.") }; return false }
            guard wish != nil else { return false }
            if use == .film { Player.shared.pauseForListening() }
            let late = Task { try? await Task.sleep(for: patience); if !Task.isCancelled, wish != nil { state = .unavailable("The camera isn't answering. Leave this page and come back to try again.") } }
            defer { late.cancel() }
            do { try await work.open(use, onFrame: onFrame); isOpen = true }
            catch { if use == .film { Player.shared.resume() }; fail(error == .none ? "There's no camera here." : "The camera can't start right now."); return false }
            if wish != nil { state = .running }
            return wish == nil
        }
        if wish == nil, isOpen { await work.close(); isOpen = false; Player.shared.resume(); return wish != nil }
        if wish != nil, isOpen, state != .running { state = .running }
        return false
    }
    private func fail(_ why: String) { state = .unavailable(why); wish = nil }

    /// The picture is joined on only while the camera runs, so the screen never meets a session that is busy starting or stopping.
    func show(in layer: AVCaptureVideoPreviewLayer) {
        guard state == .running, let rig = work as? CameraRig, layer.session !== rig.session else { return }
        preview = layer; layer.session = rig.session
    }

    func film(to url: URL, done: @escaping @MainActor @Sendable (URL?) -> Void) {
        guard state == .running, !isFilming, let rig = work as? CameraRig else { return }
        isFilming = true; filming += 1; let take = filming
        rig.film(to: url) { ok in Task { @MainActor in guard take == self.filming, self.isFilming else { return }; self.isFilming = false; done(ok ? url : nil) } }
    }
    func cut() {
        (work as? CameraRig)?.cut(); let take = filming
        Task { try? await Task.sleep(for: .seconds(6)); if take == filming { isFilming = false } } // a clip that never comes back doesn't lock the button
    }
}

/// Everything that touches the capture session, on one queue. Pictures arrive on another, because stopping a session waits
/// for the last picture to be handed over, and on the same queue the two wait for each other.
final class CameraRig: NSObject, CameraWork, AVCaptureFileOutputRecordingDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    private let movie = AVCaptureMovieFileOutput(), frames = AVCaptureVideoDataOutput()
    private let queue = DispatchQueue(label: "camera"), pictures = DispatchQueue(label: "camera.pictures")
    private var tap: FrameTap?, saved: (@Sendable (Bool) -> Void)?

    func mayUse(_ u: CameraUse) async -> Bool {
        guard AVCaptureDevice.default(for: .video) != nil else { return true } // open says that there is none
        guard await AVCaptureDevice.requestAccess(for: .video) else { return false }
        if u == .film { _ = await AVCaptureDevice.requestAccess(for: .audio) } // without it the clip is silent
        return true
    }
    func open(_ u: CameraUse, onFrame: (@Sendable (CVPixelBuffer) -> Void)?) async throws(CameraTrouble) {
        let sound = u == .film && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        if sound { _ = await Audio.run { Audio.use(.playAndRecord, options: [.defaultToSpeaker, .allowBluetoothHFP]) } }
        let r: Result<Void, CameraTrouble> = await withCheckedContinuation { c in queue.async { c.resume(returning: self.begin(u, sound: sound, onFrame)) } }
        try r.get()
    }
    func close() async { await withCheckedContinuation { c in queue.async { if self.movie.isRecording { self.movie.stopRecording() }; self.session.stopRunning(); c.resume() } } }

    private func begin(_ u: CameraUse, sound: Bool, _ onFrame: (@Sendable (CVPixelBuffer) -> Void)?) -> Result<Void, CameraTrouble> {
        let film = u == .film
        if session.inputs.isEmpty {
            guard let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: film ? .front : .back) else { return .failure(.none) }
            guard let i = try? AVCaptureDeviceInput(device: d) else { return .failure(.busy) }
            session.automaticallyConfiguresApplicationAudioSession = false // the app sets its sound itself, see Audio
            session.beginConfiguration(); defer { session.commitConfiguration() }
            session.sessionPreset = film ? .high : .vga640x480
            guard session.canAddInput(i) else { return .failure(.busy) }
            session.addInput(i)
            if sound, let m = AVCaptureDevice.default(for: .audio), let mi = try? AVCaptureDeviceInput(device: m), session.canAddInput(mi) { session.addInput(mi) }
            if film, session.canAddOutput(movie) { session.addOutput(movie) }
            if !film { frames.alwaysDiscardsLateVideoFrames = true; if session.canAddOutput(frames) { session.addOutput(frames) } }
            for c in [movie.connection(with: .video), frames.connection(with: .video)].compactMap({ $0 }) where c.isVideoRotationAngleSupported(90) { c.videoRotationAngle = 90 }
        }
        if let onFrame { let t = FrameTap(onFrame); tap = t; frames.setSampleBufferDelegate(t, queue: pictures) }
        session.startRunning()
        return session.isRunning ? .success(()) : .failure(.busy)
    }

    func film(to url: URL, done: @escaping @Sendable (Bool) -> Void) {
        queue.async { [self] in
            guard session.isRunning, !movie.isRecording, movie.connection(with: .video)?.isActive == true else { return done(false) }
            try? FileManager.default.removeItem(at: url); saved = done; movie.startRecording(to: url, recordingDelegate: self)
        }
    }
    func cut() { queue.async { [self] in if movie.isRecording { movie.stopRecording() } } }
    func fileOutput(_ o: AVCaptureFileOutput, didFinishRecordingTo url: URL, from c: [AVCaptureConnection], error: Error?) {
        let ok = error == nil || ((error as NSError?)?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool ?? false)
        queue.async { [self] in let s = saved; saved = nil; s?(ok) }
    }
}
private final class FrameTap: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let give: @Sendable (CVPixelBuffer) -> Void
    private var last = 0.0
    init(_ g: @escaping @Sendable (CVPixelBuffer) -> Void) { give = g }
    func captureOutput(_ o: AVCaptureOutput, didOutput b: CMSampleBuffer, from c: AVCaptureConnection) {
        let t = CMSampleBufferGetPresentationTimeStamp(b).seconds
        guard t - last > 0.15, let p = CMSampleBufferGetImageBuffer(b) else { return }
        last = t; give(p)
    }
}
struct CameraPreview: UIViewRepresentable {
    let camera: Camera
    final class V: UIView { override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }; var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer } }
    func makeUIView(context: Context) -> V { let v = V(); v.preview.videoGravity = .resizeAspectFill; camera.show(in: v.preview); return v }
    func updateUIView(_ v: V, context: Context) { camera.show(in: v.preview) }
}

/// Rehearsal clips: one file per situation and take, kept in the app's own folder.
enum Rehearsals {
    struct Clip: Identifiable, Equatable { let url: URL, scene: String, date: Date; var id: URL { url } }
    static let folder = URL.documentsDirectory.appending(path: "rehearsals", directoryHint: .isDirectory)
    static func newFile(_ scene: String, now: Date = .now, in f: URL = folder) -> URL {
        try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true)
        return f.appending(path: "\(scene)-\(Int(now.timeIntervalSince1970)).mov")
    }
    static func parse(_ u: URL) -> Clip? {
        let p = u.deletingPathExtension().lastPathComponent.split(separator: "-")
        guard p.count == 2, let t = Double(p[1]) else { return nil }
        return Clip(url: u, scene: String(p[0]), date: Date(timeIntervalSince1970: t))
    }
    static func clips(in f: URL = folder) -> [Clip] {
        ((try? FileManager.default.contentsOfDirectory(at: f, includingPropertiesForKeys: nil)) ?? []).compactMap(parse).sorted { $0.date < $1.date }
    }
}
