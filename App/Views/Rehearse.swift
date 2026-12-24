import AVKit
import NepaliCore
import SwiftUI

/// Film yourself saying your introduction, then watch the first take beside the newest.
struct Rehearse: View {
    @Environment(\.scenePhase) private var phase
    @State private var camera = Camera()
    @State private var clips = Rehearsals.clips()
    @State private var isComparing = false
    @State private var asksDelete = false

    var body: some View {
        ZStack {
            Color(hex: 0x0B1030).ignoresSafeArea()
            if isComparing, let first = clips.first, let last = clips.last { compare(first, last) } else { film }
        }
        .foregroundStyle(Color.cream)
        .task { await camera.start(film: true) }
        .onDisappear { if camera.isFilming { camera.cut() }; camera.stop(); Player.shared.resume() }
        .onChange(of: phase) { _, p in if p == .active, !isComparing { Task { await camera.start(film: true) } } else if p == .background { if camera.isFilming { camera.cut() }; camera.stop() } }
    }

    private var film: some View {
        ZStack(alignment: .bottom) {
            if camera.state == .running { CameraPreview(session: camera.session).ignoresSafeArea().accessibilityLabel("You, in the front camera") }
            VStack(alignment: .leading, spacing: 4) {
                Text(camera.isFilming ? "Recording" : "Introduce yourself to the camera").font(.subheadline).opacity(0.85)
                ForEach(lines, id: \.self) { l in Text(l).font(.nepali(25)).fixedSize(horizontal: false, vertical: true) }
                if case .unavailable(let why) = camera.state { ContentUnavailableView("Rehearse needs your camera", systemImage: "video", description: Text(why)).padding(.bottom, 100) } else { Spacer() }
            }
            .shadow(color: .black, radius: 6).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22).padding(.top, 14)
            .background(alignment: .top) { LinearGradient(colors: [.black.opacity(0.7), .black.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 300).ignoresSafeArea() }
            VStack(spacing: 14) {
                Button(action: record) {
                    ZStack { Circle().strokeBorder(Color.cream, lineWidth: 4); RoundedRectangle(cornerRadius: camera.isFilming ? 8 : 30).fill(Color(hex: 0xE8405A)).padding(camera.isFilming ? 22 : 9) }.frame(width: 76, height: 76)
                }.disabled(camera.state != .running).opacity(camera.state == .running ? 1 : 0.4).accessibilityLabel(camera.isFilming ? "Stop" : "Record")
                Button("Watch your takes") { isComparing = true; camera.stop() }.frame(minHeight: 44).opacity(clips.isEmpty || camera.isFilming ? 0 : 1).disabled(clips.isEmpty || camera.isFilming)
            }.padding(.bottom, 14).animation(.snappy, value: camera.isFilming)
        }
    }
    /// The place where you live is yours to fill in.
    private var lines: [String] { Content.shared.film.map { $0.contains("बस्छु") ? "म … मा बस्छु।" : $0 } }

    private func compare(_ a: Rehearsals.Clip, _ b: Rehearsals.Clip) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(a == b ? "Your introduction" : "Your introduction, then and now").font(.title.weight(.bold)).accessibilityAddTraits(.isHeader)
                HStack(spacing: 12) { take(a, a == b ? "Your first take" : "First take"); if a != b { take(b, b.date.formatted(.relative(presentation: .named))) } }
                Text("Listen for खुसी लाग्यो. Is it smoother than the first time?".mixed(nepali: 19)).opacity(0.9)
                Button("Film it again") { isComparing = false; Task { await camera.start(film: true) } }.buttonStyle(BigButton()).padding(.top, 6)
                Button("Delete the newest take", role: .destructive) { asksDelete = true }.font(.subheadline).frame(maxWidth: .infinity, minHeight: 44)
                Text("Your takes stay on this iPhone.").font(.footnote).opacity(0.8).frame(maxWidth: .infinity)
            }.padding(22)
        }
        .confirmationDialog("Delete this take? It can't be brought back.", isPresented: $asksDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { try? FileManager.default.removeItem(at: b.url); clips = Rehearsals.clips(); if clips.isEmpty { isComparing = false; Task { await camera.start(film: true) } } }
        }
    }
    private func take(_ c: Rehearsals.Clip, _ name: String) -> some View {
        VStack(alignment: .leading) { Take(url: c.url).id(c.url).aspectRatio(9 / 16, contentMode: .fit).frame(maxWidth: .infinity, maxHeight: 380).clipShape(.rect(cornerRadius: 14)); Text(name).font(.subheadline).opacity(0.85) }
    }
    private func record() {
        if camera.isFilming { camera.cut(); return }
        Player.shared.stop()
        camera.film(to: Rehearsals.newFile("intro")) { url in guard url != nil else { return }; clips = Rehearsals.clips(); isComparing = true; camera.stop() }
    }
}
private struct Take: View {
    @State private var player: AVPlayer
    init(url: URL) { _player = State(initialValue: AVPlayer(url: url)) }
    var body: some View { VideoPlayer(player: player).onDisappear { player.pause() } }
}
