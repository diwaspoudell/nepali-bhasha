import AVFoundation
@testable import NepaliCore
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
    /// The learner's own words, with a stand-in for the model that a simulator can't run.
    @Test func ownWordsAreUnderstoodOrAskedAgain() async throws {
        let c = Content.shared, i = c["mahango"]!, store = Store(file: URL.temporaryDirectory.appending(path: "\(UUID()).json"))
        defer { Mind.shared.pretend = nil }
        for (meaning, sure, settles, answers) in [("soft", 0.9, true, true), ("soft", 0.4, false, false), ("walk", 0.9, true, false)] {
            Mind.shared.pretend = { _ in Understood(heard: "धेरै भयो", meaning: meaning, sure: sure) }
            let play = Play(.driver, store: store); play.isFast = true; Player.shared.isSilent = true
            let asked = Task { try await play.make(Prompt(item: i, line: i.line, cue: i.ask, tiles: Item.words(i.ne, i.ro), others: [c["bhaigo"]!])) }
            var m: Making?; while m == nil { if case .make(let x) = play.panel { m = x } else { try await Task.sleep(for: .milliseconds(5)) } }
            let done = await play.ownWords(m!, .init(heard: .nothing, shape: nil, sound: []))
            #expect(done == settles && m!.isDone == answers, "\(meaning) \(sure)")
            if answers { #expect(try await asked.value.answer == .helped) } else { #expect(m!.instead == (settles ? c["bhaigo"] : nil)); play.leave() }
        }
    }
    @Test func aDownloadIsKeptOnlyIfItsRight() throws {
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString); try Data("abc".utf8).write(to: f)
        #expect(try Fetch.sum(f) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }
    @Test func rehearsalsStayInOrder() throws {
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString)
        for t in [300, 100, 200] { try Data().write(to: Rehearsals.newFile("intro", now: Date(timeIntervalSince1970: Double(t)), in: f)) }
        #expect(Rehearsals.clips(in: f).map(\.date.timeIntervalSince1970) == [100, 200, 300] && Rehearsals.clips(in: f)[0].scene == "intro")
    }
    @Test func theHuntWantsTwoLooksThatAgree() {
        let h = Hunt(), cup = h.target, all = Sight.all
        h.saw(cup); #expect(!h.isFound); h.saw(all[4]); h.saw(cup); #expect(!h.isFound); h.saw(cup); #expect(h.isFound)
        h.next(knowing: [cup.ne, all[1].ne]); #expect(h.target == all[2] && !h.isFound)
        h.saw(all[1]); h.saw(all[1]); #expect(h.other == all[1])
        h.next(knowing: Set(all.map(\.ne))); #expect(h.target == all[3])
    }
    @Test func everyPictureOpensAndFits() async throws {
        #expect(Picture.all.count >= 30)
        for (n, i) in Picture.all {
            #expect(Bundle.main.url(forResource: n, withExtension: "jpg") != nil, "\(n)")
            for (w, h) in [(402, 542), (375, 390), (440, 600)] as [(Float, Float)] { let f = Picture.fit(i, width: w, height: h, zoom: 1.09); #expect(f.x >= 0 && f.y >= 0 && f.x + f.z <= 1.0001 && f.y + f.w <= 1.0001, "\(n)") }
        }
        let stock = try #require(FilmStock.shared); #expect(await stock.load("a-wait") != nil)
        let cover = try #require(await stock.printed("k-glad", .house, dot: 3, width: 300, height: 401, scale: 2)); #expect(cover.size == CGSize(width: 150, height: 200.5))
    }
    @Test func everyPoseHasAPicture() {
        for p in [Place.arrive, .sky, .street(driver: 0), .street(driver: 1), .street(driver: 2), .ride, .house, .kitchen] { for n in p.pictures { #expect(Picture.all[n] != nil, "\(n)") } }
    }
    @Test func aLineIsBuiltFromItsTiles() throws {
        let i = try #require(Content.shared["mahango"]), p = Prompt(item: i, line: i.line, cue: i.ask, isNew: false, hint: "", note: nil, newPieces: [], tiles: i.tiles, lead: nil, others: [])
        let m = Making(p, pace: .steady, known: Content.shared.items.filter { $0.level == .word }, building: true)
        #expect(m.order.count == i.tiles.count + 2 && Set(m.order.map { $0[0] }).count == m.order.count)
        while let n = m.next { m.used.append(try #require(m.order.firstIndex { $0[0] == n[0] })) }
        #expect(m.answer == .easy); m.misses = 1; #expect(m.answer == .helped); m.misses = 2; #expect(m.answer == .missed)
    }
    @Test func theWidgetAsksOnlyForLinesYouHaveMet() throws {
        let f = URL.temporaryDirectory.appending(path: "\(UUID()).json"), c = Content.shared, a = Store(file: f); var night = Tonight("taxi")
        #expect(Store.glance(a.learner).ask(on: 100) == nil)
        a.change { me in for id in ["kati", "mahango"] { me.answer(c[id]!, .easy, today: 100, tonight: &night) } }
        let g = Store.glance(a.learner); #expect(g.asks.count == 2 && Set((100...101).compactMap { g.ask(on: $0)?.ne }).count == 2)
    }
    @Test func aMouthOpensWhileALineIsSaid() async throws {
        let p = Player.shared, line = "नमस्ते। आउनुस्, बस्नुस्।"; try #require(Voices.shared.clip(line, .mother) != nil)
        var widest: Float = 0; let say = Task { await p.say(line, as: .mother) }
        for _ in 0..<40 { try await Task.sleep(for: .milliseconds(40)); widest = max(widest, p.mouth) }
        #expect(await say.value && widest > 0.5); try await Task.sleep(for: .milliseconds(200)); #expect(p.mouth == 0)
    }
}
