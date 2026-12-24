import AVFoundation
import Observation
import SwiftUI

/// The back camera for naming things, the front one for filming a rehearsal.
@MainActor @Observable
final class Camera: NSObject {
    enum State: Equatable { case off, running, unavailable(String) }
    private(set) var state = State.off
    private(set) var isFilming = false
    // made only when the camera starts: SwiftUI builds a Camera each time a page is drawn, and a session is slow to make
    @ObservationIgnored private(set) lazy var session = AVCaptureSession()
    @ObservationIgnored private lazy var movie = AVCaptureMovieFileOutput()
    @ObservationIgnored private lazy var frames = AVCaptureVideoDataOutput()
    @ObservationIgnored private let queue = DispatchQueue(label: "camera")
    @ObservationIgnored private var tap: FrameTap?
    @ObservationIgnored private var saved: ((URL?) -> Void)?

    func start(film: Bool, onFrame: (@Sendable (CVPixelBuffer) -> Void)? = nil) async {
        guard state != .running else { return }
        guard let d = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: film ? .front : .back) else { state = .unavailable("There's no camera here."); return }
        guard await AVCaptureDevice.requestAccess(for: .video) else { state = .unavailable("Turn on the camera for Nepali Teacher in Settings."); return }
        guard let i = try? AVCaptureDeviceInput(device: d) else { state = .unavailable("The camera can't start right now."); return }
        let mic = film ? await AVCaptureDevice.requestAccess(for: .audio) : false
        session.beginConfiguration()
        session.sessionPreset = film ? .high : .vga640x480
        if session.canAddInput(i) { session.addInput(i) }
        if mic, let m = AVCaptureDevice.default(for: .audio), let mi = try? AVCaptureDeviceInput(device: m), session.canAddInput(mi) { session.addInput(mi) }
        if film { if session.canAddOutput(movie) { session.addOutput(movie) } }
        if let onFrame {
            let t = FrameTap(onFrame); tap = t
            frames.alwaysDiscardsLateVideoFrames = true
            frames.setSampleBufferDelegate(t, queue: queue)
            if session.canAddOutput(frames) { session.addOutput(frames) }
        }
        for c in [film ? movie.connection(with: .video) : nil, onFrame != nil ? frames.connection(with: .video) : nil].compactMap({ $0 }) where c.isVideoRotationAngleSupported(90) { c.videoRotationAngle = 90 }
        session.commitConfiguration()
        nonisolated(unsafe) let s = session; queue.async { s.startRunning() }
        state = .running
    }
    func stop() { guard state == .running else { return }; nonisolated(unsafe) let s = session; queue.async { s.stopRunning() }; state = .off }

    func film(to url: URL, done: @escaping (URL?) -> Void) {
        guard state == .running, !isFilming else { return }
        try? FileManager.default.removeItem(at: url)
        saved = done; isFilming = true
        movie.startRecording(to: url, recordingDelegate: self)
    }
    func cut() { movie.stopRecording() }
}
extension Camera: AVCaptureFileOutputRecordingDelegate {
    nonisolated func fileOutput(_ o: AVCaptureFileOutput, didFinishRecordingTo url: URL, from c: [AVCaptureConnection], error: Error?) {
        let ok = error == nil || ((error as NSError?)?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool ?? false)
        Task { @MainActor in self.isFilming = false; self.saved?(ok ? url : nil); self.saved = nil }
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
    let session: AVCaptureSession
    final class V: UIView { override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }; var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer } }
    func makeUIView(context: Context) -> V { let v = V(); v.preview.session = session; v.preview.videoGravity = .resizeAspectFill; return v }
    func updateUIView(_ v: V, context: Context) {}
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
