import NepaliCore
import os
import SwiftUI

/// A small hunt around the room: a Nepali word, and the camera to find the thing with.
struct Lens: View {
    @Environment(Store.self) private var store
    @Environment(\.scenePhase) private var phase
    @State private var camera = Camera()
    @State private var hunt = Hunt()
    @State private var gate = Gate()

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(hex: 0x16050B).ignoresSafeArea()
            if camera.state == .running { CameraPreview(camera: camera).ignoresSafeArea().accessibilityLabel(hunt.other.map { "Camera. It sees \($0.en)" } ?? "Camera") }
            if case .unavailable(let why) = camera.state { ContentUnavailableView("Lens needs your camera", systemImage: "camera", description: Text(why)).padding(.bottom, 260) }
            VStack(alignment: .leading, spacing: 0) {
                if let o = hunt.other, !hunt.isFound { label(o).frame(maxWidth: .infinity).padding(.bottom, 60).transition(.opacity) }
                panel
            }
            .padding(.horizontal, 22).padding(.bottom, 14)
            .background(alignment: .bottom) { LinearGradient(colors: [.black.opacity(0), .black.opacity(0.75)], startPoint: .top, endPoint: .bottom).frame(height: 330).ignoresSafeArea() }
        }
        .foregroundStyle(Color.cream).animation(.easeOut(duration: 0.25), value: hunt.other).animation(.easeOut(duration: 0.25), value: hunt.isFound)
        .sensoryFeedback(.success, trigger: hunt.isFound) { _, now in now }
        .task { hunt.begin(knowing: store.found); await start() }
        .onDisappear { camera.stop() }
        .onChange(of: phase) { _, p in if p == .active { Task { await start() } } else if p == .background { camera.stop() } } // not on inactive: the question about the camera does that too
        .onChange(of: hunt.isFound) { _, yes in if yes { store.find(hunt.target.ne); Task { await Player.shared.say(hunt.target.ne) } } }
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(hunt.isFound ? "There it is" : "Find this").font(.subheadline).opacity(0.85)
            HStack {
                Text(hunt.target.ne).font(.nepali(54)).minimumScaleFactor(0.6)
                Spacer()
                if Voices.shared.clip(hunt.target.ne) != nil { Button { Task { await Player.shared.say(hunt.target.ne) } } label: { Image(systemName: "speaker.wave.2").frame(width: 44, height: 44) }.accessibilityLabel("Hear it") }
            }
            if hunt.isFound || store.learner.showsRoman { Text(hunt.target.ro).opacity(0.85) }
            if hunt.isFound || hunt.isTold {
                Text(hunt.target.en).opacity(0.85)
                if hunt.isFound, let s = hunt.sentence { Text(s.ne).font(.nepali(24)).padding(.top, 8); Text(s.en).font(.subheadline).opacity(0.85) }
            }
            HStack(spacing: 10) {
                if hunt.isFound { Button("Next") { hunt.next(knowing: store.found) }.buttonStyle(BigButton()) }
                else {
                    if !hunt.isTold { Button("What is it?") { hunt.isTold = true }.buttonStyle(BigButton(quiet: true)) }
                    Button("Not here") { hunt.next(knowing: store.found) }.buttonStyle(BigButton(quiet: true))
                }
            }.padding(.top, 12)
            Text("\(store.found.count) of \(Sight.all.count) found. Pictures stay on this iPhone.").font(.footnote).opacity(0.8).padding(.top, 8)
        }.shadow(color: .black.opacity(0.6), radius: 6)
    }
    private func label(_ s: Sight) -> some View {
        VStack(spacing: 0) { Text(s.ne).font(.nepali(26)); Text(s.en).font(.footnote).opacity(0.85) }.padding(.horizontal, 18).padding(.vertical, 8).background(.black.opacity(0.5), in: .rect(cornerRadius: 16)).accessibilityElement(children: .combine)
    }
    private func start() async {
        let hunt = hunt, gate = gate
        await camera.start(film: false) { frame in
            guard gate.enter() else { return }
            let f = Frame(picture: frame)
            Task { let s = await Spotter.name(f.picture); gate.leave(); await hunt.saw(s) }
        }
    }
}

/// What to look for, and what the camera sees. A thing counts once two looks in a row agree.
@MainActor @Observable final class Hunt {
    private(set) var target = Sight.all[0]
    private(set) var other: Sight?
    private(set) var isFound = false
    var isTold = false
    @ObservationIgnored private var last: Sight?
    @ObservationIgnored private var blanks = 0

    func begin(knowing found: Set<String>) { if found.contains(target.ne) { next(knowing: found) } }
    /// The next thing not found yet, in the list's order, and round again once all are found.
    func next(knowing found: Set<String>) {
        let all = Sight.all, at = all.firstIndex(of: target) ?? 0, later = (1...all.count).map { all[(at + $0) % all.count] }
        target = later.first { !found.contains($0.ne) } ?? later[0]; isFound = false; isTold = false; other = nil; last = nil
    }
    func saw(_ s: Sight?) {
        guard !isFound else { return }
        defer { last = s }
        guard let s else { blanks += 1; if blanks > 4 { other = nil }; return }
        blanks = 0; guard s == last else { return }
        if s == target { isFound = true; other = nil } else { other = s }
    }
    var sentence: Line? { Content.shared.things.first { $0.ne == target.ne }?.sentence }
}

/// One camera picture on its way to being named. Nothing else holds on to it.
private struct Frame: @unchecked Sendable { let picture: CVPixelBuffer }

/// Lets one frame through at a time. If naming one takes too long, the next one goes ahead without it.
final class Gate: Sendable {
    private let since = OSAllocatedUnfairLock<ContinuousClock.Instant?>(initialState: nil)
    private let longest: Duration
    init(longest: Duration = .seconds(4)) { self.longest = longest }
    func enter() -> Bool { since.withLock { s in if let t = s, t.duration(to: .now) < longest { return false }; s = .now; return true } }
    func leave() { since.withLock { $0 = nil } }
}
