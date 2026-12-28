import Foundation
import Testing
@testable import NepaliCore

/// The app has to say, ask and throw out the same as tools/talk, where the talks were tried.
struct TalkTests {
    struct Row: Decodable { var role, content: String; var means, en: String? }
    struct Msg: Decodable { var role, content: String }
    struct Wrong: Decodable { var at, weight: Int; var what: [String] }
    struct Talk: Decodable { var who, level: String; var turns: [Row], faults: [Wrong], notes: [String] }
    struct Slip: Decodable { let line: String, isSlip: Bool; init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); line = try c.decode(String.self); isSlip = try c.decode(Bool.self) } }
    struct File: Decodable { var sounds, plain, english: [[String]]; var reading: [Msg], slips: [Slip], drawn: [[String]]; var talks: [Talk]; var close: [Close], again: [Again], near: [Near] }
    struct Near: Decodable { var line: String, near: [String]; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); line = try c.decode(String.self); near = try c.decode([String].self) } }
    struct Close: Decodable { var a, b: String, score: Double; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); a = try c.decode(String.self); b = try c.decode(String.self); score = try c.decode(Double.self) } }
    struct Again: Decodable { var talk: [[String]], english, found: String; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); talk = try c.decode([[String]].self); english = try c.decode(String.self); found = try c.decode(String.self) } }
    let f = try! JSONDecoder().decode(File.self, from: Data(contentsOf: Bundle.module.url(forResource: "talk", withExtension: "json", subdirectory: "Fixtures")!)), rules = TalkRules.shared
    private func turns(_ t: Talk) -> [TalkTurn] { t.turns.map { $0.role == "user" ? TalkTurn(learner: $0.content) : TalkTurn(reply: $0.content, means: $0.means ?? "", english: $0.en ?? "") } }
    private func same(_ r: Request, _ m: [Msg]) {
        #expect(r.system == m[0].content); #expect(r.messages.map(\.text) == m.dropFirst().map(\.content)); #expect(r.messages.map(\.fromModel) == m.dropFirst().map { $0.role == "assistant" })
    }

    let head = Head(when: "Saturday, 26 December, evening", day: ["You saw a kite on the roof."], wants: ["You want to repair the radio."], kept: ["They told you (yesterday): They bought a guitar."], heard: ["Buwa told you (2 days ago): They have a new office."], aim: "ask about yesterday", bond: "my mother", calls: ["aama": "मामु"])

    @Test func soundsAreTheSame() { for x in f.sounds { #expect(Sounds.say(x[0]) == x[1], "\(x[0])"); #expect(Sounds.latin(x[0]) == x[2], "\(x[0])") } }
    @Test func spellingIsTheSame() { for x in f.plain { #expect(TalkRules.plain(x[0]) == x[1]) } }
    @Test func whatTheModelIsGivenIsTheSame() {
        var h = head; h.aim = ""; var all = Array(turns(f.talks[0])[..<9]); for i in all.indices where all[i].isLearner { all[i].note = rules.note(Array(all[...i]), aim: head.aim) }
        same(rules.loaded("aama", all, head: h), f.reading)
        for t in f.talks { let all = turns(t); var n = 0; for i in all.indices where all[i].isLearner { #expect(rules.note(Array(all[...i]), recall: i == 2 ? ["You told them (yesterday): x"] : []) == t.notes[n]); n += 1 } }
    }
    @Test func whatComesBackIsWeighedTheSame() {
        for x in f.close { #expect(abs(rules.closeness(x.a, x.b) - x.score) < 0.001, "\(x.a) and \(x.b)") }
        for x in f.again { #expect(rules.again(x.english, after: x.talk.map { TalkTurn(reply: "x", means: $0[1], english: $0[0]) }) ?? "" == x.found, "\(x.english)") }
    }
    @Test func aDayIsAboutTheSame() { for x in f.drawn { let p = x[1].split(separator: "-").map { Int($0)! }, d = Household.drawn(x[0], cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 20))!, rules, cal); #expect([d.0, d.1] == [x[2], x[3]], "\(x)") } }
    /// What a model that thinks in English lets slip.
    @Test func translatedNepaliIsHeard() {
        for (l, w) in [("त्यो साग हो जुन म काट्दै थिएँ।", "put together like English: जुन"), ("ओहो, उसले राम्रो मान्छे हो।", "ले with हो"), ("अलि थोरै थप, माया।", "a pet name: माया"), ("तिमी राम्री देखिन्छौ।", "takes them for a woman: राम्री")] { #expect(rules.faults(l, after: [], english: "").map(\.what).contains(w), "\(l)") }
        for l in ["जुन पनि हुन्छ।", "उसले भनेको हो।", "उसले किनेको घर हो।", "मेरी आमा राम्री।"] { #expect(!rules.faults(l, after: [], english: "").contains { $0.weight > 2 }, "\(l)") }
    }
    @Test func theTeacherHearsTheSameSlips() {
        for s in f.slips { #expect(rules.hasSlip(s.line) == s.isSlip, "\(s.line)") }
        let a = rules.file.aims, she = { (l: String) in TalkTurn(reply: l, means: "", english: "x") }, me = { (l: String) in TalkTurn(learner: l) }
        #expect(rules.hint([she("के किन्यौ?"), me("मैले आलु किन्यो")]) == a["slip"]); #expect(rules.hint([she("के किन्यौ?"), me("मैले आलु किनेँ")]).isEmpty); #expect(rules.hint([she("ल।"), me("बुझिनँ")]).isEmpty)
        #expect(rules.hint([me("बुझिनँ"), she("आलु।"), me("बुझिनँ")]) == a["lost"]); #expect(rules.hint([me("हो"), she("ल।"), me("ठिक छ"), she("ल।"), me("अँ")]) == a["short"]); #expect(rules.hint([she("किन?"), me("काम थियो"), she("कहाँ?"), me("अफिसमा धेरै काम थियो")]) == a["asks"])
    }
    @Test func englishWordsSoundTheSame() { for x in f.english { #expect(TalkRules.englishKey(x[0]) == x[1], "\(x[0])") } }
    @Test func everydayEnglishIsLetIn() {
        for l in ["म आज बिजी छु।", "टेन्सनले मरेँ।", "विकेन्डमा मुभी हेरौँ।"] { #expect(rules.faults(l, after: []).allSatisfy { $0.weight < 2 }, "\(l)") }
        #expect(rules.faults("मिर्चौटी खाऊ।", after: []).contains { $0.weight == 3 })
    }
    /// At home an ask for later is soft: बनाउनु है, not बनाऊ.
    @Test func anAskForLaterIsNoOrder() {
        for (a, b) in [("भोलि पिरो बनाऊ है।", "भोलि पिरो बनाउनु है।"), ("पछि फोन गर है।", "पछि फोन गर्नु है।"), ("भोलि छाता लैजाऊ।", "भोलि छाता लैजानु है।")] { #expect(rules.faults(a, after: []).contains { $0.what.hasPrefix("an order") }, "\(a)"); #expect(!rules.faults(b, after: []).contains { $0.what.hasPrefix("an order") }, "\(b)") }
        #expect(!rules.faults("अब बस।", after: []).contains { $0.what.hasPrefix("an order") })
    }
    @Test func theSameRepliesAreThrownOut() {
        for t in f.talks { let all = turns(t); for w in t.faults { let got = rules.faults(all[w.at].text, after: Array(all[..<w.at]), english: all[w.at].english ?? ""); #expect(got.map(\.what) == w.what, "\(all[w.at].text)"); #expect(got.map(\.weight).reduce(0, +) == w.weight) } }
    }
    @Test func anAnswerIsReadWhileItsWritten() {
        #expect(rules.read("They mean: I'm tired\nI answer: Sit down.\nIn Nepali: बस न।\nMore").nepali == "बस न।"); #expect(rules.read("They mean: I'm ti").english == ""); #expect(rules.read("Frost on the greens.\nIn Nepali: ओस पर्यो।").english == "Frost on the greens.")
        #expect(rules.straight("तिमी भोक लाग्यो? केही खाऊ।", after: "x") == "तिमीलाई भोक लाग्यो? केही खाऊ।"); #expect(rules.straight("आज म धेरै जाडो लाग्यो।", after: "x") == "आज मलाई धेरै जाडो लाग्यो।"); #expect(rules.straight("मलाई भोक लाग्यो।", after: "x") == "मलाई भोक लाग्यो।"); #expect(rules.straight("म घर गएँ, भोक लाग्यो।", after: "x") == "म घर गएँ, भोक लाग्यो।")
        #expect(rules.straight("होइन, म गाडीमा मात्र चढेको छु।", after: "गाडी चलाउनुभएको छ?") == "म गाडीमा मात्र चढेको छु।" && rules.straight("हो, त्यही हो।", after: "यो तपाईंको हो?") == "हो, त्यही हो।" && rules.straight("हो।", after: "छ?") == "हो।" && rules.straight("अदुवा किनें।", after: "") == "अदुवा किनेँ।")
        for n in f.near { #expect(rules.nearby(n.line).map { $0[1] } == n.near, "\(n.line)") }
        #expect(!rules.faults("झगडा कोसँग?", after: []).contains { $0.what.hasPrefix("too low") })
        #expect(TalkRules.first(of: "बस न। चिया", isWhole: false) == "बस न।"); #expect(TalkRules.first(of: "बस न।", isWhole: false) == nil); #expect(TalkRules.first(of: "बस न।", isWhole: true) == "बस न।"); #expect(TalkRules.first(of: "हो?! ल", isWhole: false) == "हो?!"); #expect(TalkRules.first(of: "", isWhole: true) == nil)
    }
    /// A model that says what it's told to, one thing after the other, a few letters at a time.
    actor Told: Mind {
        var lines: [String], asked: [String] = [], loaded: [Request] = []
        init(_ l: [String]) { lines = l }
        func write(_ r: Request, seed: Int) async throws -> String { asked.append(r.messages.last!.text); return lines.isEmpty ? "" : lines.removeFirst() }
        func load(_ r: Request) async throws { loaded.append(r) }
        private func next(_ t: String, _ again: Bool) -> String { asked.append((again ? "again: " : "") + t); return lines.isEmpty ? "" : lines.removeFirst() }
        nonisolated func say(_ text: String, most: Int, again: Bool) -> AsyncThrowingStream<String, any Error> {
            AsyncThrowingStream { c in Task { let t = await self.next(text, again); for i in 1...max(1, t.count) { c.yield(String(t.prefix(i))) }; c.finish() } }
        }
    }
    /// What they open with is thought of while nobody waits, is said at once, and only once. Another part of the day, another word for them, or a wish to forget, and it's gone.
    @MainActor @Test func theyHaveSomethingToSayBeforeTheTap() async throws {
        let noon = Date(timeIntervalSince1970: 1_798_437_600), p = rules.places[0], m = Told(["I bought ginger.", said("I bought sweet ginger.", "मीठो अदुवा किनेँ।"), "I bought sweet ginger."])
        var h = Household(); h.bonds[p.person] = "my mother"
        let made = try await FreeTalk(p, home: h, mind: m, now: { noon }).thinkAhead(), l = made.opening(p.person, "", noon); #expect(l != nil)
        let t = FreeTalk(p, home: made, mind: Told([said("Eat.", "खाना खाऊ।", means: "I'm hungry")]), now: { noon }), first = t.beginAtOnce()
        #expect(first == l); #expect(t.turns.map(\.text) == [l?.ne]); #expect(t.home.opening(p.person, "", noon) == nil); #expect(t.beginAtOnce() == nil)
        try await t.settle(); let r = try await t.answer("भोक लाग्यो"); #expect(r.line.ne == "खाना खाऊ।")
        #expect(made.opening(p.person, "", noon.addingTimeInterval(9 * 3600)) == nil); #expect(made.opening(p.person, "beginner", noon) == nil)
        var other = made; other.bonds[p.person] = "my partner's mother"; #expect(other.opening(p.person, "", noon) == nil); other = made; other.forget(p.person); #expect(other.opening(p.person, "", noon) == nil)
        #expect(try JSONDecoder().decode(Household.self, from: JSONEncoder().encode(made)) == made)
        #expect(try JSONDecoder().decode(Household.self, from: Data(#"{"bonds":{},"calls":{},"members":{},"family":[],"owed":[]}"#.utf8)) == Household()) // as build 22 kept it
    }
    /// A first line that doesn't come back as what it was meant to be isn't said.
    @MainActor @Test func anOddFirstLineIsNeverHeard() async throws {
        let odd = "How much sweet turmeric did I buy? (It's slightly odd.)", m = Told(["I bought ginger."] + (0..<3).flatMap { _ in [said("I bought sweet ginger.", "मीठो बेसार कति किनेँ।"), odd] }), t = talk(m), l = try await t.begin()
        #expect(rules.places[0].opens.contains(l)); #expect(t.turns.map(\.text) == [l.ne]); #expect(await m.loaded.last!.messages.contains { $0.text.contains(l.ne) })
    }
    @MainActor @Test func aReplyThatHarpsOnOneThingIsWrittenAgain() async throws {
        let m = Told([said("Fix the radio first.", "पहिले रेडियो मिलाऊ।", means: "I'm tired"), said("That radio needs a wire.", "त्यसलाई तार चाहिन्छ।", means: "I'm learning to swim"), said("Maybe the radio helps.", "सायद रेडियोले मद्दत गर्छ।"), said("Whose dog is it?", "कसको कुकुर हो त्यो?")]), t = talk(m)
        for l in ["थाकेँ", "पौडी सिक्दै छु"] { _ = try await t.answer(l) }; #expect(try await t.answer("कुकुर भुक्छ").line.en == "Whose dog is it?"); #expect(await m.asked.last!.contains("Not about radio again"))
    }
    private func said(_ en: String, _ ne: String, means: String = "x") -> String { "They mean: \(means)\nI answer: \(en)\nIn Nepali: \(ne)" }
    @MainActor private func talk(_ m: any Mind) -> FreeTalk { FreeTalk(rules.places[0], mind: m) }

    @MainActor @Test func theFirstSentenceIsThereBeforeTheRest() async throws {
        let m = Told([said("Come in. The food is ready.", "भित्र आऊ। खाना तयार छ।", means: "I'm home")]), t = talk(m); var first: [Line] = []
        let r = try await t.answer("म आइपुगेँ") { first.append($0) }
        #expect(first.map(\.ne) == ["भित्र आऊ।"]); #expect(first[0].en == "Come in. The food is ready."); #expect(r.line.ne == "भित्र आऊ। खाना तयार छ।"); #expect(t.turns.count == 2); #expect(t.records.last?.means == "I'm home"); #expect(t.records.last?.first != nil)
    }
    @MainActor @Test func aPoorReplyIsWrittenAgain() async throws {
        let m = Told([said("Eat.", "मिर्चौटी खुन्दाल। खाऊ।"), said("Sit down, eat.", "ल बस। खाना खाऊ।")]), t = talk(m); var first: [Line] = []
        let r = try await t.answer("भोक लाग्यो") { first.append($0) }
        #expect(first.map(\.ne) == ["ल बस।"]); #expect(r.line.ne == "ल बस। खाना खाऊ।"); #expect(t.records.last?.tries == 2); #expect(await m.asked.last!.hasPrefix("again: भोक लाग्यो")); #expect(await m.asked.last!.hasSuffix("(Say it another way.)"))
    }
    /// What's wrong after the first sentence isn't said.
    @MainActor @Test func aPoorSecondSentenceIsLeftOut() async throws {
        let t = talk(Told([said("Come in.", "भित्र आऊ। मिर्चौटी खुन्दाल।")])); #expect(try await t.answer("म आएँ").line.ne == "भित्र आऊ।")
    }
    @MainActor @Test func whenTheModelGivesNothingTheTalkIsAsItWas() async {
        let t = talk(Told([])); t.open(rules.places[0].opens[0])
        await #expect(throws: (any Error).self) { try await t.answer("के गर्दै हुनुहुन्छ?") }; #expect(t.turns.count == 1); #expect(t.records.isEmpty)
    }
    @MainActor @Test func signsLandOnTheReplyBefore() async throws {
        let t = talk(Told([said("Come in.", "भित्र आऊ।"), said("Come here.", "यता आऊ।")]))
        _ = try await t.answer("म आएँ"); _ = try await t.answer("बुझिनँ"); #expect(t.records[0].signs == [.didntUnderstand]); t.mark(.thatsOff); #expect(t.records[1].signs == [.thatsOff]); t.waited(sound: 1400, pause: 600); #expect(t.records[1].sound == 1400)
    }
    /// A long talk is read afresh from its newest turns, and nothing of it is lost for the memory.
    @MainActor @Test func aLongTalkStillFits() async throws {
        let m = Told((0..<16).map { said("\(String(UnicodeScalar(UInt8(97 + $0))))own it is.", "\(["आलु", "साग", "दाल", "भात"][$0 % 4]) \(["राम्रो", "मिठो", "तातो", "चिसो"][$0 / 4]) छ।") }), t = talk(m); t.open(rules.places[0].opens[0])
        for i in 0..<16 { _ = try await t.answer("अनि \(i)?"); try await t.tidy() }
        #expect(t.turns.count == 33); let l = await m.loaded; #expect(l.count == 1); #expect(l[0].messages.count < 40)
    }

    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    /// Three visits: she remembers, her days differ, and he knows only what she passed on.
    @MainActor @Test func eachRemembersOnlyWhatTheyWereTold() async throws {
        let c = cal, d1 = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 19))!, d2 = d1.addingTimeInterval(86400), aama = rules.places.first { $0.person == "aama" }!, buwa = rules.places.first { $0.person == "buwa" }!
        let m = Told(["I dried chillies.\n- I swept the yard.\nI slept too long.", said("I milked the moon.", "छतमा चिसो छ।", means: "nothing yet"), "It's cold on the roof.", said("It's cold on the roof.", "छतमा चिसो छ।", means: "nothing yet"), "It is cold on the roof. (It's normal.)", said("Play something.", "ल बजाऊ त।", means: "I bought a guitar"), "They: They bought a guitar.\nThey: They are afraid of the boss.\nI: My sister may visit.", "1"])
        let t = FreeTalk(aama, mind: m, calendar: c, now: { d1 })
        #expect(try await t.begin().en == "It's cold on the roof."); #expect(t.turns.count == 1); #expect(t.records.isEmpty); #expect(await m.asked.contains { $0.hasPrefix("again: ") && $0.hasSuffix("(Something else.)") })
        _ = try await t.answer("मैले गितार किनेँ"); _ = t.close(); #expect(t.home.owed.count == 1); let home = try await t.remember(); #expect(home.owed.isEmpty)
        #expect(home.members["aama"]?.days["2026-12-26"] == ["I dried chillies.", "I swept the yard."]); #expect(home.members["aama"]?.kept.count == 3); #expect(home.family.map(\.english) == ["They bought a guitar."])
        let hers = home.head("aama", d2, rules, c), his = home.head("buwa", d2, rules, c)
        #expect(hers.kept.first == "They told you (yesterday): They bought a guitar."); #expect(hers.day.isEmpty); #expect(hers.heard.isEmpty)
        #expect(his.kept.isEmpty); #expect(his.heard == ["Aama told you (yesterday) about the person you talk to now: They bought a guitar."]); #expect(!rules.loaded("buwa", [], head: his).system.contains("afraid"))
        #expect(home.dayRequest("aama", d2, rules, c) != nil); #expect(home.dayRequest("aama", d1, rules, c) == nil)
        var later = home; #expect(later.keep("aama", "They sold the guitar they bought.\nI: My knee aches.", d2, rules, c) == ["sold the guitar they bought."]); #expect(later.members["aama"]?.kept.map(\.english) == ["They are afraid of the boss.", "My sister may visit.", "sold the guitar they bought.", "My knee aches."])
        for i in 0..<8 { _ = later.keep("aama", "They: Plan number\(["one", "two", "three", "four", "five", "six", "seven", "eight"][i]) \(["cat", "dog", "bus", "tea", "sun", "pen", "cup", "hat"][i]).", d2, rules, c) }
        #expect(later.recall("aama", d2, [TalkTurn(learner: "साथी"), TalkTurn(reply: "x", means: "", english: "The boss?")], rules, c).first == "They told you (yesterday): They are afraid of the boss.")
        #expect(home.recall("aama", d2, [TalkTurn(learner: "हिजो मैले के भनेको थिएँ?")], rules, c).contains("They told you (yesterday): They bought a guitar."))
        var h = home; h.forget("aama"); #expect(h.isEmpty); #expect(FreeTalk(buwa, home: h, mind: m).home == h)
        #expect(try JSONDecoder().decode(Household.self, from: JSONEncoder().encode(home)) == home)
    }

    /// "Don't tell Buwa" is kept, and nothing from that talk is passed on, whatever the model would do.
    @MainActor @Test func aSecretStaysWhereItWasTold() async throws {
        let c = cal, d = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 19))!, turns = [TalkTurn(reply: "ल भित्र आऊ।", means: "", english: "Come in."), TalkTurn(learner: "म बाइक किन्दै छु"), TalkTurn(reply: "बाइक?", means: "I'm buying a bike", english: "A bike?"), TalkTurn(learner: "बुवालाई नभन्नु है"), TalkTurn(reply: "भन्दिनँ।", means: "nothing yet", english: "I won't.")]
        var h = Household(); let quiet = h.hush("aama", turns, d, rules, c), open = h.hush("aama", Array(turns.prefix(3)), d, rules, c); #expect(quiet); #expect(!open); #expect(h.members["aama"]?.kept.map(\.english) == ["asked you to tell nobody: I'm buying a bike"]); #expect(h.family.isEmpty)
        for l in ["मैले केही नभनेको", "आमाले भन्नुभयो"] { #expect(!rules.isHush(l)) }; #expect(rules.isHush("don't tell Dad"))
        #expect(h.openToAll("aama", ["They talked about buying a bike.", "They had many meetings."], rules) == ["They had many meetings."])
        h.owe("aama", turns, d); let m = Told(["They: Buying a bike soon.", "1"]), t = FreeTalk(rules.places.first { $0.person == "aama" }!, home: h, mind: m, calendar: c, now: { d }); let after = try await t.remember(); #expect(after.family.isEmpty)
    }

    /// Nobody says namaste to family, and nobody keeps asking when someone comes.
    @Test func nobodyGreetsFamilyLikeATextbook() {
        for l in rules.file.style.map({ $0[1] }) + rules.places.flatMap({ $0.opens.map(\.ne) }) { #expect(!l.contains("नमस्ते")); #expect(!l.contains("कहिले आउ")) }
    }
}
