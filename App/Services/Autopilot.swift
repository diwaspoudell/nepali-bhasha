import NepaliCore
import SwiftUI

#if DEBUG
/// Plays the app by itself so that every screen can be photographed. BOT is who's playing: quick, some (help first), slow (hardly follows), muted, silent, or fluent (answers in other words).
/// SCENE is where it starts: visit, pages, or a scene's name. SHOTS is a folder on the Mac: it asks for a picture by writing a file there, and waits until it's gone.
@MainActor enum Autopilot {
    private static let env = ProcessInfo.processInfo.environment
    private static var kind: String? { env["BOT"] }
    /// Fewer frames when it plays fast, because a simulator draws every one of them with the processor.
    static var isFast: Bool { kind != nil && env["LIVE"] == nil }
    private static var number = 0, times: [String: Int] = [:], go: (String) -> Void = { _ in }, plays = 0, seen: Set<String> = []
    private static weak var store: Store?

    static func start(_ s: Store, go g: @escaping (String) -> Void) {
        guard kind != nil else { return }
        go = g; store = s; Player.shared.isSilent = env["LIVE"] == nil
        let from = env["SCENE"] ?? "visit"
        if from == "real" { go("home"); Task { await real() } } else if from == "pages" { go("home"); Task { await pages() } } else { go(from) }
    }
    private static func answers(_ m: Moment, _ tries: Int) -> Caught {
        let right = Caught.line(m.names[m.wanted[0]]!, isBuilt: false)
        if kind == "fluent" { return Meaning.shared.kinds[m.turn]?.last.map { .meant($0, said: "their own words") } ?? right } // whatever kind of answer the course doesn't teach there
        return switch kind { case "quick": right; case "silent": .nothing; case "slow": m.tip != nil ? (tries % 2 == 0 ? right : .unplaced(said: "other words")) : plays == 1 && m.names[m.wanted[0]] != "ate" ? .out : tries < 2 ? .other : right; default: m.tip != nil || tries > 1 ? right : .out }
    }
    /// A free talk without the model, so that its screens can be looked at: what it would say is written here.
    private actor Written: Mind {

        private let all = [("nothing yet", "The wind was cold on the roof today.", "आज छतमा चिसो हावा थियो।"), ("I'm home", "You look tired. Sit down for a bit.", "थाकेको देखिन्छौ। एकछिन बस न।"), ("what did you do today", "I watered the plants. The tomatoes are ripe already.", "बिरुवामा पानी हालेँ। गोलभेँडा पाकिसकेछ।"), ("I'm tired", "Rest a little.", "अलिक आराम गर।"), ("I didn't understand", "Did you eat already?", "खाना खायौ?")]
        func write(_ r: Request, seed: Int) async throws -> String { r.most == 90 ? "You watered the plants." : "" }
        func load(_ r: Request) async throws {}
        private func next(_ t: String) -> String { let a = all[t.contains("आइपुगेँ") ? 1 : t.contains("गर्नुभयो") ? 2 : t.contains("थाक्यो") ? 3 : t.contains("बुझिनँ") ? 4 : 0]; return "1. \(a.0)\n2. \(a.2)\n3. \(a.1)" }
        func nepali(_ english: String) async throws -> [String] { for a in all { if let i = Self.parts(a.1).firstIndex(of: english) { return [Self.parts(a.2)[i]] } }; return ["ल हुन्छ।"] }
        private static func parts(_ s: String) -> [String] { var out = [""]; for c in s { if c == " ", let l = out.last?.last, ".?!।".contains(l) { out.append("") } else { out[out.count - 1].append(c) } }; return out }
        nonisolated func say(_ text: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error> {
            AsyncThrowingStream { c in Task { let t = await self.next(text); for i in stride(from: 20, to: t.count, by: 20) { c.yield(String(t.prefix(i))); try? await Task.sleep(for: .milliseconds(40)) }; c.yield(t); c.finish() } }
        }
    }
    static func talk() -> Talking? {
        guard kind != nil else { return nil }
        let t = Talking(TalkRules.shared.places[0], speaks: kind == "fluent" ? .well : .new, mind: Written()); var lines = ["म आइपुगेँ", "आज के गर्नुभयो त?", "म आज थाक्यो", "How do I say expensive?", "How do I say \"my bees are angry\"?"]; if kind != "fluent" { lines.insert("बुझिनँ", at: 1) }
        let end: () -> Void = { times["finished"] = 1; try? Data().write(to: folder.appending(path: "finished")) }
        t.stand = {
            await rest(0.6); await photo(!t.offers.isEmpty ? "talk-offer" : lines.count > 3 ? "talk-listening" : ["talk-end", "talk-expensive", "talk-slip", "talk-day"][lines.count]); guard !lines.isEmpty else { await rest(0.5); end(); try? await Task.sleep(for: .seconds(600)); return nil }
            if lines.count == 1 { Task { await rest(1.5); await photo("talk-no-line"); end() } } // there's no checked line for that, and the app says so and waits
            return lines.removeFirst()
        }
        Task { await rest(0.4); await photo("talk-start") }
        return t
    }
    /// The learner looks at something else in the middle of a talk, for real: the script outside opens another app, and then this one again. Nothing is tapped. The microphone is made up, and like an iPhone's it opens only for an app that's in front.
    static func left() -> Talking {
        let next = { @MainActor @Sendable () -> String in plays += 1; return ["म आइपुगेँ", "आज के गर्नुभयो त?", "म आज थाक्यो"][plays % 3] }
        let ears = Microphone(silence: .seconds(30), longest: .seconds(60), open: { tell in
            guard await MainActor.run(body: { UIApplication.shared.applicationState == .active }) else { return nil }
            let speaks = Task { try? await Task.sleep(for: .seconds(4)); if !Task.isCancelled { tell(0.1, .all([0.1, 0.1])) } }; return { speaks.cancel() }
        }, may: { true }, writes: { _ in await next() })
        let t = Talking(TalkRules.shared.places[0], speaks: .well, mind: Written(), ears: ears)
        Task {
            @MainActor func wait(_ s: Talking.State, _ long: Double = 40) async { let b = Date.now; while t.state != s, Date.now.timeIntervalSince(b) < long { await rest(0.05) } }
            while UIApplication.shared.applicationState != .active { await rest(0.05) }
            for s in [Talking.State.listening, .speaking] { // both while they listen and while they speak
                await wait(s); let was = t.state.name; await aside(); let had = t.records.count, b = Date.now; while t.records.count <= had, Date.now.timeIntervalSince(b) < 40 { await rest(0.1) }
                number += 1; tell("left while it was \(was): \(t.records.count > had ? "went on by itself after \(String(format: "%.1f", Date.now.timeIntervalSince(b))) s" : "NOT ANSWERED, \(t.state.name)")"); guard t.records.count > had else { number += 1; return tell(Openings.all.suffix(30).joined(separator: "\n")) }
            }
            number += 1; tell(Openings.all.suffix(30).joined(separator: "\n")); await photo("left"); try? Data().write(to: folder.appending(path: "finished"))
        }
        return t
    }
    /// The whole thing with the real model: fetch it, talk, remember, talk again. Only for a Mac with Apple's own chip. No microphone: what the learner says is written here.
    private static func real() async {
        func note(_ s: String) { number += 1; tell(s) }; if env["PART"] == "after" { number = 100 } // beside what was written before it was closed
        let s = Supplies.shared, a = Date.now; s.fetch(); while s.state != .ready || !Supplies.isAll { if case .stopped(let w) = s.state { note("fetching stopped: \(w)"); try? Data().write(to: folder.appending(path: "finished")); return }; await rest(1) }
        note("fetched in \(Int(Date.now.timeIntervalSince(a))) s. \(Talker.room)")
        for role in [Voices.Role.mother, .father] {
            let b = Date.now, v = await Speaker.shared.say("हेलो, सन्चै छौ?", as: role)
            let why = await Speaker.shared.trouble
            note("voice of the \(role): \(v.map { String(format: "%.1f s of sound", Double($0.sound.count) / $0.rate) } ?? "NOTHING SAID, \(why)") in \(String(format: "%.1f", Date.now.timeIntervalSince(b))) s")
        }
        for e in ["You forgot your umbrella?", "Is the baby healthy?", "A watch?", "I will not tell anyone.", "Drink some hot tea then.", "Just a quiet evening is fine.", "You made mustard pickle, didn't you?", "Next month we move to a new room."] {
            let b = Date.now, t: String; do { t = try await Sayer.shared.say(e).joined(separator: " / ") } catch { t = "NOTHING SAID, \(error)" }; note("\(e) | \(t) | \(Int(Date.now.timeIntervalSince(b) * 1000)) ms")
        }
        do { let b = Date.now, a = await Senses.shared.of(Recall.shared.asking("नयाँ जुत्ता")), c = await Senses.shared.of(Recall.shared.asking("नयाँ जुत्ता")); note(a == nil || a != c ? "the meaning: NOTHING SAID" : "the meaning: \(a!.count) numbers, twice in \(Int(Date.now.timeIntervalSince(b) * 1000)) ms") }
        if ["", "talks"].contains(env["PART"] ?? "") { for lines in [["आमा, म आइपुगेँ। आज अफिसमा धेरै बिजी थिएँ", "भोलि म एउटा गितार किन्न जाँदै छु", "तपाईंले आज के गर्नुभयो?", "बुझिनँ", "How do I say \"expensive\"?", "ल म सुत्न गएँ"], ["हिजो मैले के किन्ने भनेको थिएँ, सम्झना छ?", "हो, अलि महँगो पर्‍यो"]] {
            var left = lines, isOver = false; let t = Talking(TalkRules.shared.places[0], speaks: .well, kin: ["mother": Relation(who: "my mother", word: "aama")])
            t.stand = { if left.isEmpty { isOver = true; try? await Task.sleep(for: .seconds(3600)); return nil }; return left.removeFirst() }
            let b = Date.now; t.start(); while !isOver, Date.now.timeIntervalSince(b) < 1500 { if case .stuck(let w) = t.state { note("stuck: \(w)"); break }; await rest(0.5) }
            note("began with \(t.first ?? "nothing"), over after \(Int(Date.now.timeIntervalSince(b))) s, \(Talker.room)"); t.leave(); while Remembered.work != nil { await rest(0.5) }
        } }
        // What people do with a talk: tap while the next one is still being thought of, go on after a pause, leave in the middle of an answer and tap again, look at something else, and close the app in the middle.
        if env["PART"] == "rough" || env["PART"] == "after" {
            let people = ["mother": Relation(who: "my mother", word: "aama"), "father": Relation(who: "my father", word: "buwa")]
            func away(_ s: Double) async { await aside(s) }
            /// Talks until every line is answered, or for so many seconds.
            func held(_ what: String, _ lines: [String], for long: Double = 900, meanwhile: @escaping @MainActor (Talking, Int) async -> Void = { _, _ in }) async -> Talking {
                var left = lines, isOver = false; let t = Talking(TalkRules.shared.places[0], speaks: .well, kin: people), b = Date.now
                t.stand = { if left.isEmpty { isOver = true; try? await Task.sleep(for: .seconds(3600)); return nil }; let l = left.removeFirst(), n = lines.count - left.count; Task { await meanwhile(t, n) }; if n == 1, what == "a pause" { t.think("आज के"); await rest(3) }; return l }
                t.start(); Remembered.thinkAhead(speaks: ""); var line: Double?
                while !isOver, Date.now.timeIntervalSince(b) < long { if line == nil, t.line != nil { line = Date.now.timeIntervalSince(b); Remembered.thinkAhead(speaks: "") }; if case .stuck(let w) = t.state { note("\(what) stuck: \(w)"); break }; await rest(0.2) }
                note("\(what): first line after \(line ?? -1) s, \(isOver ? "answered" : long < 900 ? "left" : "NOT ANSWERED"), \(t.records.map { "\($0.heard) > \($0.reply)" }), \(Talker.room)"); return t
            }
            if env["PART"] == "after" { (await held("after closing the app", ["आज के गर्नुभयो?"])).leave() } else {
                Remembered.home.bonds = ["aama": "my mother", "buwa": "my father"]; Remembered.thinkAhead(speaks: ""); await rest(4) // it's in the middle of it
                (await held("a tap in between", ["आज के गर्नुभयो?"])).leave()
                (await held("a pause", ["आज के गर्नुभयो?"])).leave()
                (await held("left in the middle", ["भोलि म बजार जान्छु"], for: 12)).leave()
                (await held("tapped again", ["भोलि म बजार जान्छु"])).leave()
                (await held("a look at something else", ["म थाकेँ", "चिया खानुभयो?"]) { _, n in await rest(5); await away(n == 1 ? 3 : 25) }).leave()
                _ = await held("the app closes", ["भोलि म बजार जान्छु"]) { _, _ in await rest(5); note("openings so far:\n" + Openings.all.joined(separator: "\n")); try? Data().write(to: folder.appending(path: "kill")); try? await Task.sleep(for: .seconds(600)) }
            }
        }
        // Open, talk, leave and open again, many times: straight away while the last talk is still being remembered, after a short look at something else, and after a long one.
        if ["", "openings"].contains(env["PART"] ?? "") { for i in 0..<4 { // a line takes two minutes on GitHub's Mac, so once each way
            var isOver = false, n = 0; let t = Talking(TalkRules.shared.places[i % 2], speaks: .well, kin: ["mother": Relation(who: "my mother", word: "aama"), "father": Relation(who: "my father", word: "buwa")])
            t.stand = { n += 1; if n > 1 { isOver = true; try? await Task.sleep(for: .seconds(3600)); return nil }; return "आज के गर्नुभयो?" }
            if i > 0 { Remembered.thinkAhead(speaks: ""); while Remembered.work != nil { await rest(0.5) } } // after the first one each has something ready
            let b = Date.now; t.start(); var line: Double?; while !isOver, Date.now.timeIntervalSince(b) < 600 { if line == nil, t.line != nil { line = Date.now.timeIntervalSince(b) }; if case .stuck(let w) = t.state { note("round \(i) stuck: \(w)"); break }; await rest(0.2) }
            note("round \(i): first line after \(line ?? -1) s, \(isOver ? "answered" : "NOT ANSWERED"), \(Talker.room)"); t.leave()
            if i % 4 > 1 { NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil); await rest(i % 4 == 2 ? 3 : 25); NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil) } else if i % 4 == 1 { while Remembered.work != nil { await rest(0.5) } }
        } }
        note(Openings.all.joined(separator: "\n"))
        let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]; for x in [try? e.encode(Kept.all), try? e.encode(Remembered.home)] { if let x { note(String(decoding: x, as: UTF8.self)) } }
        await rest(0.5); try? Data().write(to: folder.appending(path: "finished"))
    }
    static func play(_ p: Playing) {
        guard let kind else { return }
        p.isFast = env["LIVE"] == nil; plays += 1; let me = plays; var tries: [String: Int] = [:]
        if kind == "muted", !p.isMuted, me > 1 { p.quiet(true) }
        p.stand = { m in
            await rest(0.3); await photo("\(me)-listening-\(m.names[m.wanted[0]]!)"); tries[m.wanted[0], default: 0] += 1; await rest(0.1); let a = answers(m, tries[m.wanted[0]]!); Lately.shared.add(a, to: m, seconds: 2.4, loudest: 0.08); return a
        }
        Task {
            var last = ""; let began = Date.now
            while Date.now.timeIntervalSince(began) < 400, me == plays, !p.isOver {
                await rest(0.12); let now = "\(p.panel)\(p.page)\(p.put.count)"; guard now != last else { continue }
                last = now; await rest(0.45)
                switch p.panel {
                case .choose(let o):
                    await photo("\(me)-" + o[0].id); if me == 1, o[0].id == "in" { await rest(2); await photo("1-in") }; let ids = o.map(\.id)
                    if ids.contains("lost") { p.press(kind == "slow" ? "lost" : "0") } else if kind == "muted", ids.contains("quiet") { p.press("quiet") } else { p.press(ids[0]) }
                case .who: await photo("\(me)-who"); p.met(Relation(who: env["WHO"] ?? "my mother", word: env["WORD"] ?? "mami"))
                case .camera: await rest(1); await photo("\(me)-camera"); p.press("none")
                case .build(let m):
                    let want = m.tiles.isEmpty ? [] : m.wanted[0].split(separator: " ").map { String($0.unicodeScalars.filter { !"।?,!.".unicodeScalars.contains($0) }) }
                    if p.put.isEmpty { await photo("\(me)-build") }
                    if p.put.count < want.count, let i = m.tiles.indices.first(where: { m.tiles[$0][0] == want[p.put.count] && !p.put.contains($0) }) { p.place(i) } else { await photo("\(me)-built"); p.press("sent") }
                case .none: if p.page != Page() { await photo("\(me)-says") }
                default: break
                }
            }
        }
        Task { await pages(after: me, p) }
    }
    /// Whatever stands between the scenes. It goes on by itself until it has played as many as SCENES says.
    private static func pages(after me: Int, _ p: Playing) async {
        while me == plays, !p.isOver { await rest(0.2) }
        await rest(0.8)
        guard me == plays else { return }
        if me == 1 { await photo("noticed"); let a = Date.now; go("questions"); await rest(2); tell("questions after \(Date.now.timeIntervalSince(a)) s, model \(String(describing: Asker.wait)), asks \(String(describing: store?.family.wish.open))"); await photo("questions"); await rest(3); await photo("questions") }
        go("home"); await rest(2.5); await photo("home")
        guard me < Int(env["SCENES"] ?? "3")!, let store else { return await pages() }
        go(store.family.standing.next()[0].id)
    }
    /// The pages about the learner, with somebody invented in them.
    private static func pages() async {
        guard let store else { return }
        if store.family.standing.n == 0 {
            store.family { f in for (l, w) in [("namaste", Happened.alone), ("fine", .alone), ("ate", .helped), ("busy", .meant), ("tasty", .built)] { f.standing.note(l, w, in: "first") }; f.standing.finish("first", isFirst: true); f.standing.note("namaste", .alone, in: "shop"); f.standing.finish("tea"); f.hasVisited = true; f.kin["mother"] = Relation(who: "grandmother", word: "bajai"); f.change { $0.pick("grandmother", in: .people); $0.pick("food and cooking", in: .wants) } }
            go("noticed"); await rest(1.5); await photo("noticed"); go("home"); await rest(1.6); await photo("home")
        }
        store.family { $0.kin["mother"] = Relation(who: "my mother", word: "aama") }; go("start"); await rest(1.4); await photo("start"); go("speaks"); await rest(1.4); await photo("speaks"); go("arriving"); await rest(1.4); await photo("arriving"); go("people"); await rest(4); await photo("people"); go("you"); await rest(1.6); await photo("you"); go("understood"); await rest(1.6); await photo("understood"); go("heard"); await rest(1.6); await photo("heard")
        // Two free talks that were never held, so that there's something to show.
        let kept = { (ne: String, en: String, by: String, more: String) in #"{"ne":"\#(ne)","en":"\#(en)","by":"\#(by)","knows":["aama"\#(more)],"day":"2026-12-26","talk":1,"secret":false}"# }
        let home = #"{"members":{},"family":[],"bonds":{},"calls":{},"owed":[],"grown":{"n":1,"marks":{"ate":{"state":2,"places":["aama/ate/the kitchen"],"last":0,"gap":0},"askate":{"state":2,"places":["aama/ate/the kitchen"],"last":0,"gap":0}},"tried":{"ate":0},"last":"ate","new":["ate","askate"],"who":"aama"},"kept":{"all":[\#(kept("भोलि म गितार किन्न जान्छु", "I'm going to buy a guitar tomorrow", "them", "")),\#(kept("मलाई बजाएर सुनाउनु है!", "Play for me!", "aama", ""))]}}"#
        let turn = { (ms: Int) in #"{"heard":"भोलि म गितार किन्न जान्छु","means":"I'm going to buy a guitar","plan":"A guitar? Play for me!","reply":"गिटार? मलाई बजाएर सुनाउनु है!","ms":\#(ms + 900),"tries":1,"check":[],"signs":[],"first":\#(ms),"sound":\#(ms + 200),"pause":700}"# }
        if let h = try? JSONDecoder().decode(Household.self, from: Data(home.replacing(#""new":["ate","askate"]"#, with: #""new":[],"word":"okay""#).utf8)) { Remembered.home = h }; go("people"); await rest(3.5); await photo("people")
        if let h = try? JSONDecoder().decode(Household.self, from: Data(home.utf8)) { Remembered.home = h }
        Kept.put(Data(#"[{"app":"0","model":"m","prompt":"p","person":"aama","goal":"g","level":"","turns":[\#(turn(1300)),\#(turn(2100))],"sent":false}]"#.utf8))
        for x in ["people", "who", "remembered", "quick"] { go(x); await rest(1.4); await photo(x) }
        times["finished"] = 1; try? Data().write(to: folder.appending(path: "finished"))
    }
    /// The app's own drawing of its window, for a Mac whose simulator can't be photographed from outside.
    private static func mine() -> Data? {
        guard let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return nil }
        let f = UIGraphicsImageRendererFormat(); f.scale = 1
        return UIGraphicsImageRenderer(bounds: w.bounds, format: f).jpegData(withCompressionQuality: 0.8) { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: false) }
    }
    private static var folder: URL { URL(filePath: env["SHOTS"] ?? NSTemporaryDirectory(), directoryHint: .isDirectory) }
    private static func photo(_ s: String) async {
        times[s, default: 0] += 1 // each kind of screen a few times is enough
        guard env["SHOTS"] != nil, times[s]! < 3, number < Int(env["MOST"] ?? "40")! || ["noticed", "home", "you", "understood", "heard", "questions", "start", "speaks", "arriving", "people", "who", "remembered", "quick"].contains(s) else { return }
        number += 1; let n = "\(String(format: "%02d", number))-\(s)", f = folder.appending(path: "want-\(n)"); try? mine()?.write(to: folder.appending(path: "mine-\(n).jpg")); try? Data().write(to: f)
        for _ in 0..<600 where FileManager.default.fileExists(atPath: f.path) { await rest(0.1) }
    }
    /// A line for whoever reads the log.
    private static func tell(_ s: String) { try? Data(s.utf8).write(to: folder.appending(path: "note-\(number)")) }
    /// Another app in front for so many seconds, for real: the script outside does it.
    private static func aside(_ s: Double = 6) async {
        try? Data("\(Int(s))".utf8).write(to: folder.appending(path: "away")); let b = Date.now
        while UIApplication.shared.applicationState != .background, Date.now.timeIntervalSince(b) < 60 { await rest(0.05) }; while UIApplication.shared.applicationState != .active, Date.now.timeIntervalSince(b) < 180 { await rest(0.05) }
    }
    private static func rest(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
}
#else
@MainActor enum Autopilot { static let isFast = false; static func start(_: Store, go: (String) -> Void) {}; static func play(_: Playing) {} }
#endif
