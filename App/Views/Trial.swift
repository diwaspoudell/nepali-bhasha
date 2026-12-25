import NepaliCore
import SwiftUI

/// How well Apple's model on this iPhone understands forty-nine invented people. Not for learners: only builds for testing lead here.
struct Trial: View {
    private struct Result: Identifiable { let talk: Talk, faults: [String], seconds: Double; var id: Int { talk.n } }
    @State private var done: [Result] = []
    @State private var state = Asker.isReady ? "" : "Apple Intelligence isn't on or isn't ready on this iPhone, so setup asks with choices here."
    @State private var isRunning = false

    private var summary: String {
        let wrong = done.reduce(0) { $0 + $1.faults.count }, clean = done.count { $0.faults.isEmpty }, time = done.reduce(0) { $0 + $1.seconds } / Double(max(1, done.count))
        return "\(clean) of \(done.count) conversations without a mistake, \(done.count * 6 - wrong) of \(done.count * 6) answers right, \(time.formatted(.number.precision(.fractionLength(1)))) seconds each"
    }
    var body: some View {
        List {
            Section {
                if !state.isEmpty { Text(state) }
                if !done.isEmpty { Text(summary).font(.headline); ShareLink("Send the results", item: ([summary] + done.flatMap { r in r.faults.map { "\(r.talk.n) \(r.talk.kind): \($0)" } }).joined(separator: "\n")) }
                Button(isRunning ? "Running" : "Run all 49 conversations") { run() }.disabled(isRunning || !Asker.isReady)
            }
            ForEach(done.filter { !$0.faults.isEmpty }) { r in
                VStack(alignment: .leading, spacing: 4) { Text("\(r.talk.n), \(r.talk.kind)").font(.subheadline.weight(.semibold)); ForEach(r.faults, id: \.self) { Text($0).font(.footnote).foregroundStyle(.secondary) } }
            }
        }
        .navigationTitle("Understanding").preferredColorScheme(.dark)
    }
    private func run() {
        isRunning = true; done = []; state = ""
        Task {
            let asker = Asker()
            do {
                for t in try Talk.all() {
                    let from = ContinuousClock.now
                    var stops: [String] = []
                    let w = await t.play { said, q, w in do { return try await asker.read(said, asked: q, known: w) } catch { stops.append("the model stopped: \(error)".prefix(160).description); return Reading() } }
                    done.append(Result(talk: t, faults: t.faults(w) + stops, seconds: (ContinuousClock.now - from) / .seconds(1)))
                }
            } catch { state = "The conversations can't be read." }
            isRunning = false
        }
    }
}
