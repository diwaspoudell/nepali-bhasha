import NepaliCore
import SwiftUI

/// The bigger download, offered where a learner looks at what they can say. Nobody needs it.
struct MindSection: View {
    @State private var isAsking = false
    private var mind: Mind { .shared }
    var body: some View {
        Section {
            switch mind.state {
            case .unsuited: EmptyView()
            case .absent: Button("Download, \(Mind.size)") { mind.download() }
            case .fetching(let p): VStack(alignment: .leading, spacing: 8) { ProgressView(value: p) { Text("Downloading, \(p.formatted(.percent.precision(.fractionLength(0))))") }; Button("Stop", role: .cancel) { mind.stop() } }.buttonStyle(.borderless)
            case .checking, .waking: Text("Checking the download")
            case .ready: Button("Remove it, \(Mind.size)", role: .destructive) { isAsking = true }.confirmationDialog("Remove it?", isPresented: $isAsking) { Button("Remove", role: .destructive) { mind.remove() } }
            case .failed(let why): VStack(alignment: .leading, spacing: 8) { Text(why); Button("Try again") { mind.download() } }.buttonStyle(.borderless)
            }
        } header: { Text("Your own words") } footer: {
            Text(mind.state == .ready ? "People in the scenes now try to understand you in your own words. They get it wrong sometimes, and ask again when they aren't sure." : "An optional extra: people in the scenes try to understand you in your own words, not only the lines you've learned. It's a language model called Gemma, it works on this iPhone, and nothing you say is sent anywhere. Keep the app open on Wi-Fi while it downloads.")
        }
    }
}
