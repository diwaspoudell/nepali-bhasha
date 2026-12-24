import AVFoundation
import NepaliCore
import Testing
@testable import NepaliBhasha

@MainActor @Suite struct AppTests {
    @Test func remembersAcrossLaunches() throws {
        let f = URL.temporaryDirectory.appending(path: "\(UUID()).json"), c = Content.shared
        var night = Tonight("taxi"); let a = Store(file: f)
        a.change { me in for id in ["kati", "mahango"] { me.answer(c[id]!, .easy, today: 100, tonight: &night) }; me.finish("taxi", good: true, tonight: night, today: 100) }
        a.remember([[Double](repeating: 0.5, count: 13)], saying: "कति?")
        let b = Store(file: f)
        #expect(b.learner.strength("kati") == 1 && b.learner.evenings.count == 1 && b.voice["कति?"]?.count == 1)
    }
    @Test func aBrokenFileIsKeptAside() throws {
        let f = URL.temporaryDirectory.appending(path: "\(UUID()).json"); try Data("not this".utf8).write(to: f)
        #expect(Store(file: f).learner.isNew)
        #expect(FileManager.default.fileExists(atPath: f.appendingPathExtension("unreadable").path))
    }
    @Test func everyVoiceFileOpens() throws {
        for i in Content.shared.items where !i.isListening { let p = try AVAudioPlayer(contentsOf: #require(Voices.shared.clip(i.ne))); #expect(p.duration > 0.2 && p.duration < 6, "\(i.id)") }
    }
    @Test func matchesSpeechThroughTheIPhonesOwnAudio() throws {
        let words = ["कति?", "महँगो", "दाइ", "पुग्यो", "आमा", "अलि महँगो भयो दाइ।"]
        for w in words {
            let g = Ear.shape(of: try Microphone.sound(of: #require(Voices.shared.clip(w))))
            #expect(Ear.judge(g, wanted: w, against: Voices.shared.candidates(for: w)) == .right, "\(w)")
            let other = words.first { $0 != w && Voices.shared.candidates(for: $0)[w] != nil }
            if let other { #expect(Ear.judge(g, wanted: other, against: Voices.shared.candidates(for: other)) != .right, "\(w) taken for \(other)") }
        }
    }
    @Test func findsTheLineInEnglish() {
        let f = Finder()
        for (q, en) in [("how much does it cost", "How much do you charge?"), ("could you speak more slowly", "Please speak slowly."), ("stop here", "Stop here."), ("where is the bathroom", "Where's the toilet?"), ("I'm full", "It's delicious, but I've had enough.")] { #expect(f.closest(q)?.en == en, "\(q)") }
        #expect(f.closest("purple monkeys orbit saturn") == nil)
    }
    @Test func rehearsalsStayInOrder() throws {
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString)
        for t in [300, 100, 200] { try Data().write(to: Rehearsals.newFile("intro", now: Date(timeIntervalSince1970: Double(t)), in: f)) }
        #expect(Rehearsals.clips(in: f).map(\.date.timeIntervalSince1970) == [100, 200, 300] && Rehearsals.clips(in: f)[0].scene == "intro")
    }
}
