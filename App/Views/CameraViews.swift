import ARKit
import AVKit
import RealityKit
import SwiftUI

struct NoCamera: View { let why: String; var body: some View { ContentUnavailableView("No camera here", systemImage: "camera.fill", description: Text(why)).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.ridgePanel) } }

/// Point at a thing, and its Nepali name is pinned to it in the room.
struct HuntView: View {
    @Environment(AppModel.self) private var app
    @State private var hunt = Hunt()
    var body: some View {
        ZStack {
            if ARWorldTrackingConfiguration.isSupported { ARRoom(hunt: hunt).ignoresSafeArea() } else { NoCamera(why: "The word hunt needs an iPhone's back camera.").ignoresSafeArea() }
            ForEach(hunt.pins) { p in
                if let at = p.screen { Button { Voice.shared.say(p.thing.ne) } label: { VStack(spacing: 0) { Text(p.thing.ne).font(.anek(22, .bold)); Text(p.thing.ro).font(.anek(14)).opacity(0.7) } }.buttonStyle(.plain).foregroundStyle(Color(red: 0.09, green: 0.1, blue: 0.17)).padding(.horizontal, 14).padding(.vertical, 6).background(.white, in: .rect(cornerRadius: 16)).shadow(radius: 6, y: 3).position(at).accessibilityLabel("\(p.thing.ne), \(p.thing.en)") }
            }
            Circle().strokeBorder(.white, lineWidth: 3).frame(width: 74).shadow(radius: 4).opacity(hunt.looking ? 0.4 : 1).accessibilityHidden(true)
        }
        .overlay(alignment: .top) { HStack { RoundIcon(name: "xmark", label: "Close") { app.cover = nil }; Spacer(); Text("\(hunt.pins.count) named").font(.anek(16, .bold)).padding(.horizontal, 18).padding(.vertical, 10).glassEffect(.regular, in: .capsule) }.padding(.horizontal, 14) }
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) { Text("Find something called").font(.anek(16)).foregroundStyle(Color.soft); HStack(alignment: .firstTextBaseline, spacing: 8) { Text(hunt.want.ne).font(.anek(33, .heavy)); Text(hunt.want.ro).font(.anek(18)).foregroundStyle(Color.soft); Spacer(); Button("Skip") { hunt.skip() }.font(.anek(16, .semibold)).foregroundStyle(Color.lake) } }
                if let s = hunt.said { Text(s).font(.anek(17)).fixedSize(horizontal: false, vertical: true) }
                Button(hunt.looking ? "Looking…" : "Is it this?") { Task { await hunt.look() } }.buttonStyle(.big).disabled(hunt.looking || !hunt.ready).padding(.bottom, 4)
            }.foregroundStyle(Color.ink).padding(16).background(Color.ground, in: .rect(cornerRadius: 26)).padding(.horizontal, 14)
        }.sensoryFeedback(.success, trigger: hunt.pins.count)
    }
}

@MainActor @Observable
final class Hunt {
    struct Pin: Identifiable { let id = UUID(); let thing: Course.Thing; let place: SIMD3<Float>; var screen: CGPoint? }
    var pins: [Pin] = []
    var want: Course.Thing
    var said: String?
    var looking = false
    var ready = false
    @ObservationIgnored weak var view: ARView?
    @ObservationIgnored private var queue: [Course.Thing]
    private let spotter = ThingSpotter(things: Course.shared.things)

    init() {
        // things most rooms have come first
        let indoors: Set<String> = ["cup", "bottle", "glass", "plate", "spoon", "chair", "table", "book", "pen", "door", "window", "light", "clock-or-watch", "bag", "shoe", "glasses", "phone", "bed"]
        var q = Course.shared.things.filter { indoors.contains($0.id) }.shuffled()
        want = q.removeFirst(); queue = q
    }
    func skip() { queue.append(want); want = queue.removeFirst(); said = nil }

    func look() async {
        guard let view, let frame = view.session.currentFrame, !looking else { return }
        looking = true; defer { looking = false }
        // the middle of the picture, turned upright
        let full = CIImage(cvPixelBuffer: frame.capturedImage).oriented(.right), e = full.extent, side = min(e.width, e.height) * 0.7
        guard let img = CIContext().createCGImage(full, from: CGRect(x: e.midX - side / 2, y: e.midY - side / 2, width: side, height: side)) else { return }
        let mid = CGPoint(x: view.bounds.midX, y: view.bounds.midY), hit = view.raycast(from: mid, allowing: .estimatedPlane, alignment: .any).first?.worldTransform.columns.3
        let place = hit.map { SIMD3($0.x, $0.y, $0.z) } ?? { let m = frame.camera.transform, f = m.columns.2; return SIMD3(m.columns.3.x - f.x * 0.7, m.columns.3.y - f.y * 0.7, m.columns.3.z - f.z * 0.7) }()
        guard let t = await spotter.spot(img) else { said = "I can't tell what that is. Move closer, or try something else."; return }
        if !pins.contains(where: { $0.thing.id == t.id }) { pins.append(Pin(thing: t, place: place)) }
        if t.id == want.id { said = "Yes, \(t.ne) is \(t.en)."; if !queue.isEmpty { want = queue.removeFirst() } }
        else { said = "That looks like \(t.ne), \(t.ro): \(t.en). Keep looking."; queue.removeAll { $0.id == t.id } }
        Voice.shared.sayIfPossible(t.ne)
    }
    func track() {
        guard let view else { return }
        ready = view.session.currentFrame != nil
        let cam = view.cameraTransform
        for i in pins.indices {
            let ahead = simd_dot(pins[i].place - cam.translation, cam.matrix.columns.2.xyz) < 0
            pins[i].screen = ahead ? view.project(pins[i].place) : nil
        }
    }
}
private extension SIMD4<Float> { var xyz: SIMD3<Float> { SIMD3(x, y, z) } }

private struct ARRoom: UIViewRepresentable {
    let hunt: Hunt
    @MainActor final class C: NSObject { var link: CADisplayLink?; let hunt: Hunt; init(_ h: Hunt) { hunt = h }; @objc func tick() { hunt.track() } }
    func makeCoordinator() -> C { C(hunt) }
    func makeUIView(context: Context) -> ARView {
        let v = ARView(frame: .zero), c = ARWorldTrackingConfiguration(); c.planeDetection = [.horizontal, .vertical]
        v.session.run(c); hunt.view = v
        let l = CADisplayLink(target: context.coordinator, selector: #selector(C.tick)); l.preferredFrameRateRange = .init(minimum: 15, maximum: 30); l.add(to: .main, forMode: .common); context.coordinator.link = l
        return v
    }
    func updateUIView(_ v: ARView, context: Context) {}
    static func dismantleUIView(_ v: ARView, coordinator: C) { coordinator.link?.invalidate(); v.session.pause() }
}

/// Numbers on your fingers, and a namaste, read by the front camera.
struct HandsView: View {
    @Environment(AppModel.self) private var app
    @State private var cam = Camera()
    @State private var seen = HandReader.Seen()
    @State private var held = 0
    @State private var step = 0
    @State private var order = Course.shared.numbers.shuffled()
    @State private var done = false
    private var greeting: Bool { step == order.count }
    var body: some View {
        ZStack {
            if case .unavailable(let why) = cam.state { NoCamera(why: why).ignoresSafeArea() } else { CameraPreview(session: cam.session).ignoresSafeArea().background(Color.ridgePanel) }
        }
        .overlay(alignment: .top) { HStack { RoundIcon(name: "xmark", label: "Close") { app.cover = nil }; Spacer(); Text(seen.namaste ? "Palms together" : seen.fingers.map { "I see \($0)" } ?? "Show one hand").font(.anek(16, .bold)).padding(.horizontal, 18).padding(.vertical, 10).glassEffect(.regular, in: .capsule) }.padding(.horizontal, 14) }
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                if greeting {
                    Text(done ? "नमस्ते!" : "Greet an elder").font(.anek(32, .heavy))
                    Text(done ? "Palms together at the chest is the greeting itself. The word goes with it." : "Press your palms together at your chest, fingers up, and say नमस्ते.").font(.anek(17)).foregroundStyle(Color.soft).fixedSize(horizontal: false, vertical: true)
                    if done { Button("Done") { app.cover = nil }.buttonStyle(.big) }
                } else {
                    let n = order[step]
                    HStack { VStack(alignment: .leading, spacing: 0) { Text(done ? "That's \(n.value)" : "Hold up").font(.anek(16)).foregroundStyle(done ? Color.good : .soft); HStack(alignment: .firstTextBaseline, spacing: 8) { Text(n.ne).font(.anek(40, .heavy)); Text(n.ro).font(.anek(20)).foregroundStyle(Color.soft) } }; Spacer(); SpeakButton(text: n.ne) }
                    if done { Button("Next number", action: next).buttonStyle(.big) }
                }
                if !done { Button("Skip", action: next).buttonStyle(.quiet) }
            }.foregroundStyle(Color.ink).padding(18).background(Color.ground, in: .rect(cornerRadius: 26)).padding(.horizontal, 14)
        }
        .sensoryFeedback(.success, trigger: done) { _, d in d }
        .task { await cam.start(film: false) { b in let s = HandReader.read(b, orientation: .up); Task { @MainActor in saw(s) } } }.onDisappear { cam.stop() }
    }
    /// The same sign three looks in a row counts, so a hand passing by doesn't.
    private func saw(_ s: HandReader.Seen) {
        seen = s; guard !done else { return }
        held = (greeting ? s.namaste : s.fingers == order[step].value) ? held + 1 : 0
        if held >= 3 { withAnimation(.snappy) { done = true } }
    }
    private func next() { held = 0; withAnimation(.snappy) { done = false; if greeting { app.cover = nil } else { step += 1 } } }
}

/// One line at each stop, filmed on the phone and kept there.
struct DiaryView: View {
    @Environment(AppModel.self) private var app
    @State private var cam = Camera()
    @State private var clips = Diary.clips()
    @State private var watch = false
    @State private var saved = false
    private let line = Course.shared.phrases.first { $0.id == "learning" }!
    var body: some View {
        ZStack { if case .unavailable(let why) = cam.state { NoCamera(why: why).ignoresSafeArea() } else { CameraPreview(session: cam.session).ignoresSafeArea().background(Color.ridgePanel) } }
        .overlay(alignment: .top) { HStack { RoundIcon(name: "xmark", label: "Close") { app.cover = nil }; Spacer(); if cam.isFilming { Label("Recording", systemImage: "record.circle").font(.anek(16, .bold)).foregroundStyle(Color.crimson).padding(.horizontal, 18).padding(.vertical, 10).glassEffect(.regular, in: .capsule) } }.padding(.horizontal, 14) }
        .overlay(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 10) {
                if saved { Text("\(app.course.stops[min(app.progress.stop, 7)].name), saved.").font(.anek(26, .heavy)); Text(clips.count > 1 ? "Play it beside your first one." : "Film the same line at your next stop, and the two play side by side.").font(.anek(17)).foregroundStyle(Color.soft) }
                else { Text("Read this to the camera").font(.anek(16)).foregroundStyle(Color.soft); NepaliLine(ne: "नमस्ते, \(line.ne)", ro: "Namaste, \(line.ro.prefix(1).lowercased() + line.ro.dropFirst())", size: 30) }
                Button(cam.isFilming ? "Stop" : saved ? "Film it again" : "Film it", action: film).buttonStyle(.big).disabled(cam.state != .running)
                if !clips.isEmpty, !cam.isFilming { Button(clips.count > 1 ? "Watch first and latest" : "Watch it") { watch = true }.buttonStyle(.quiet) }
            }.foregroundStyle(Color.ink).padding(18).background(Color.ground, in: .rect(cornerRadius: 26)).padding(.horizontal, 14)
        }
        .task { await cam.start(film: true) }.onDisappear { cam.stop() }
        .sheet(isPresented: $watch) { SideBySide(first: clips.first!, last: clips.count > 1 ? clips.last : nil) { u in try? FileManager.default.removeItem(at: u); clips = Diary.clips(); if clips.isEmpty { watch = false } } }
    }
    private func film() { if cam.isFilming { cam.cut() } else { saved = false; cam.film(to: Diary.newFile(stop: app.progress.stop)) { u in clips = Diary.clips(); saved = u != nil } } }
}
private struct SideBySide: View {
    let first: Diary.Clip; let last: Diary.Clip?; let delete: (URL) -> Void
    @State private var asking: Diary.Clip?
    private var shown: [Diary.Clip] { if let last { [first, last] } else { [first] } }
    private func clip(_ c: Diary.Clip) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            VideoPlayer(player: AVPlayer(url: c.url)).aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 18))
            Text(Course.shared.stops[min(c.stop, 7)].name).font(.anek(17, .bold))
            Text(c.date, style: .date).font(.anek(15)).foregroundStyle(Color.soft)
            Button("Delete", role: .destructive) { asking = c }.font(.anek(15, .semibold))
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Title(last == nil ? "Your first clip" : "First and latest")
            HStack(spacing: 10) { ForEach(shown) { clip($0) } }
            Spacer()
        }.padding(20).padding(.top, 10).background(Color.ground).foregroundStyle(Color.ink)
        .confirmationDialog("Delete this clip?", isPresented: Binding { asking != nil } set: { if !$0 { asking = nil } }, titleVisibility: .visible) { Button("Delete", role: .destructive) { if let a = asking { delete(a.url) } } }
    }
}

/// Where a Nepali speaker reads the lines in and flags wrong ones. Recordings beat the iPhone's voice.
struct BoothView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var recorder: AVAudioRecorder?
    @State private var now: String?
    @State private var have = Recordings.all()
    @State private var flags = Recordings.flags
    @State private var problem: String?
    private let lines = Course.shared.allLines
    var body: some View {
        NavigationStack {
            List(lines, id: \.ne) { l in
                row(l)
            }
            .navigationTitle("\(have.count) of \(lines.count) recorded").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { ShareLink(items: Recordings.files() + (Recordings.flagFile().map { [$0] } ?? [])) }
            }
            .alert("Couldn't record", isPresented: Binding { problem != nil } set: { if !$0 { problem = nil } }) { Button("OK") {} } message: { Text(problem ?? "") }
        }.onDisappear { recorder?.stop() }
    }
    private func row(_ l: Course.Line) -> some View {
        let done = have.contains(Recordings.key(l.ne)), on = now == l.ne, bad = flags.contains(l.ne)
        return VStack(alignment: .leading, spacing: 8) {
            Text(l.ne).font(.anek(22, .bold))
            Text(l.en.isEmpty ? l.ro : "\(l.ro) · \(l.en)").font(.anek(16)).foregroundStyle(Color.soft)
            HStack(spacing: 20) {
                Button(on ? "Stop" : done ? "Record again" : "Record", systemImage: on ? "stop.circle.fill" : "record.circle") { record(l.ne) }.tint(Color.crimson).disabled(now != nil && !on)
                if done { Button("Play", systemImage: "play.circle") { Voice.shared.say(l.ne) }.tint(Color.lake) }
                Spacer()
                Button(bad ? "Flagged" : "Sounds wrong", systemImage: bad ? "flag.fill" : "flag") { if bad { flags.remove(l.ne) } else { flags.insert(l.ne) }; Recordings.flags = flags }.tint(Color.off)
            }.font(.anek(15, .semibold)).buttonStyle(.borderless)
        }.padding(.vertical, 4)
    }
    private func record(_ ne: String) {
        if now == ne { recorder?.stop(); now = nil; have = Recordings.all(); return }
        Task {
            guard await AVAudioApplication.requestRecordPermission() else { problem = "Turn on the microphone for Nepali Bhasha in Settings."; return }
            do {
                try AVAudioSession.sharedInstance().setCategory(.playAndRecord, options: [.defaultToSpeaker]); try AVAudioSession.sharedInstance().setActive(true)
                let r = try AVAudioRecorder(url: Recordings.url(ne), settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
                if r.record() { recorder = r; now = ne } else { problem = "The microphone isn't available right now." }
            } catch { problem = "The microphone isn't available right now." }
        }
    }
}
