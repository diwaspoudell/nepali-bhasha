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
    struct File: Decodable { var sounds, plain, english: [[String]]; var reading: [Msg], slips: [Slip], drawn: [[String]]; var talks: [Talk]; var close: [Close], again: [Again], spoken, saysIt, misses, said, asked, fault: [[String]]; var days: [Day] }
    struct Day: Decodable { var text: String, kept: [String]; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); text = try c.decode(String.self); kept = try c.decode([String].self) } }
    struct Close: Decodable { var a, b: String, score: Double; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); a = try c.decode(String.self); b = try c.decode(String.self); score = try c.decode(Double.self) } }
    struct Again: Decodable { var talk: [[String]], english, found: String; init(from d: Decoder) throws { var c = try d.unkeyedContainer(); talk = try c.decode([[String]].self); english = try c.decode(String.self); found = try c.decode(String.self) } }
    let f = try! JSONDecoder().decode(File.self, from: Data(contentsOf: Bundle.module.url(forResource: "talk", withExtension: "json", subdirectory: "Fixtures")!)), rules = TalkRules.shared
    private func turns(_ t: Talk) -> [TalkTurn] { t.turns.map { $0.role == "user" ? TalkTurn(learner: $0.content) : TalkTurn(reply: $0.content, means: $0.means ?? "", english: $0.en ?? "") } }
    private func same(_ r: Request, _ m: [Msg]) {
        #expect(r.system == m[0].content); #expect(r.messages.map(\.text) == m.dropFirst().map(\.content)); #expect(r.messages.map(\.fromModel) == m.dropFirst().map { $0.role == "assistant" })
    }

    let head = Head(when: "Saturday, 26 December, evening", aim: "ask about yesterday", bond: "my mother", calls: ["aama": "मामु"])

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
    /// The owner heard "मैले देखेँ श्रीमती शर्माको रातो चङ्गा" and "भतिजालाई आज मिठाई खाएको देखेँ" in build 27: nobody is called that at home, and nobody tells it.
    @Test func peopleAreCalledAsAtHome() {
        for x in f.said { #expect(rules.called(x[0], after: "") == x[1], "\(x[0])") }
        for x in f.asked { #expect(rules.straight(x[1], after: x[0], english: x[2]) == x[3], "\(x[1])") }
        for x in f.fault { #expect(rules.calledWrong(x[0], x[1]).map { "not by name: " + $0 } ?? "" == x[2], "\(x[0])") }
        for x in f.days { #expect(rules.dayLines(x.text) == x.kept, "\(x.text)") }
        #expect(rules.faults("श्रीमती शर्माको रातो चङ्गा देखेँ।", after: [], english: "I saw Mrs. Sharma's red kite.").contains { $0.weight == 3 && $0.what.hasPrefix("not by name") })
        #expect(rules.faults("आज भतिजालाई मिठाई खाएको देखेँ।", after: [], english: "I saw my nephew eat sweets today.").contains { $0.weight == 3 && $0.what.hasPrefix("not by name") })
        #expect(rules.dayLines("I saw Mrs. Sharma's red kite today.\nI saw my nephew eat sweets today.").isEmpty); #expect(rules.spoken("I saw Mrs. Sharma's red kite.") == "I saw Sharma aunty's red kite."); #expect(rules.read("Mrs. Sharma is my aunt.\nI know.\n").means == "Sharma aunty is my aunt.")
        #expect(rules.called("काका आए।", after: "मेरो काका आउनुभयो") == "काका आउनुभयो।"); #expect(rules.file.one.contains("uncle or aunty after it") && !rules.file.one.contains("{called}"))
        #expect(["भात राम्रो छ कि?", "ठिकै छौ कि?", "घरमा छ कि छैन?", "चिया चाहिएको छ?", "थकित छौ?", "कुकुरहरू एकदमै सानो छ।", "तरकारी हेरिरहेको थिएँ।", "म बसिरहेको छु।", "सीता आउनु भयो।", "हेरचाह गर त।", "के कस्तो?", "बाटोमा सतर्क रह।", "आज व्यस्त थियौ?", "बच्चाको हेरचाह गर न।"].map { rules.straight($0, after: "x") } == ["भात राम्रो छ?", "ठिकै छौ?", "घरमा छ कि छैन?", "चिया चाहियो?", "थाक्यौ?", "कुकुरहरू एकदमै साना छन्।", "तरकारी हेर्दै थिएँ।", "म बसिरहेको छु।", "सीता आउनुभयो।", "राम्ररी जाऊ है।", "कस्तो?", "राम्ररी जाऊ है।", "आज बिजी थियौ?", "बच्चाको हेरचाह गर न।"])
        #expect(rules.straight("ठिकै छ त।", after: "मिना आन्टी कस्तो हुनुहुन्छ?") == "ठिकै हुनुहुन्छ त।" && rules.straight("ठिकै छ।", after: "तिम्रो घर कस्तो छ?") == "ठिकै छ।")
        #expect([("मैले लगाएको।", "स्वेटर लगाउनुभयो?"), ("होइन सुरेशले लगाउँदैन।", "हेलमेट लगाउँछ?"), ("होइन त, काटेको छैन।", "टोक्यो?"), ("मैले भनेको हो।", "x"), ("होइन।", "x")].map { rules.straight($0.0, after: $0.1) } == ["लगाएको छु।", "सुरेशले लगाउँदैन।", "काटेको छैन।", "मैले भनेको हो।", "होइन।"])
        #expect(rules.isUnclear("बुझिनँ") && rules.isUnclear("त्यो भनेको के हो?") && !rules.isUnclear("हजुर?") && !rules.isUnclear("फेरि भन्नुस् न")); #expect(rules.act("म भाँडा माझिदिन्छु।")?.contains("offer to do that") == true)
        #expect(["हेलमेट लगाउँछ कि नाइँ?", "सुक्यो त?", "के खायो उसले", "खाना खानुभयो?", "भोक लाग्यो?", "तिमी जान्छौ?", "यो के हो?", "रोहन आयो"].map(rules.isAboutSomeoneElse) == [true, true, true, false, false, false, false, false])
        #expect(["कससँग गयो?", "बुवा कहाँ हुनुहुन्छ", "के भन्यो।", "थाहा छैन कहाँ गयो", "उसले भन्यो कि आउँदिन", "म हेर्छु, के भयो भनेर।", "खाना खाएँ"].map(rules.isAsked) == [true, true, true, false, false, false, false])
        #expect(["म खाना खाएँ", "ल्याएँ, फ्रिजमा राखेको छु।", "को आयो?", "म घरमा छु", "खाइनँ नि"].map(rules.mine) == [["खाएँ = I did"], ["ल्याएँ = I did", "राखेको छु = I have done"], [], [], ["खाइनँ = I didn't"]])
        for w in ["aama", "buwa"] { #expect(!(rules.people[w]!.always + rules.people[w]!.wants).contains { $0.contains("Mrs") || $0.contains("nephew") }) }
        for l in TalkCourse.shared.lessons.flatMap(\.abilities).flatMap(\.topics) { #expect(!["Mrs", "Mr.", "nephew", "niece", "cousin"].contains(where: l.contains), "\(l)") }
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
        #expect(rules.hint([she("के किन्यौ?"), me("मैले आलु किन्यो")]).isEmpty); #expect(rules.hint([she("के किन्यौ?"), me("मैले आलु किनेँ")]).isEmpty); #expect(rules.hint([she("ल।"), me("बुझिनँ")]).isEmpty)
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
    /// "Just around the block." isn't "you went around".
    @Test func itIsAboutThemselves() {
        #expect([("बस वरिपरि गयौ।", "Just around the block."), ("वरिपरि गएँ।", "Just around the block."), ("बिजी छौ?", "Busy today then?"), ("धेरै काम गर्‍यौ।", "You worked a lot."), ("राम्ररी जाऊ।", "Go well.")].map { rules.faults($0.0, after: [], english: $0.1).contains { $0.what.hasPrefix("not about you") } } == [true, false, false, false, false])
    }
    @Test func theSameRepliesAreThrownOut() {
        for t in f.talks { let all = turns(t); for w in t.faults { let got = rules.faults(all[w.at].text, after: Array(all[..<w.at]), english: all[w.at].english ?? ""); #expect(got.map(\.what) == w.what, "\(all[w.at].text)"); #expect(got.map(\.weight).reduce(0, +) == w.weight) } }
    }
    @Test func anAnswerIsReadWhileItsWritten() {
        for x in f.spoken { #expect(rules.spoken(x[0]) == x[1]) }
        #expect(rules.read("I'm tired\nOh, sit down. The tea").said == ["Sit down."]); #expect(rules.read("I'm tired\nSit do").said == []); #expect(rules.read("I'm tired. So tired.").said == []); #expect(rules.read("I'm tired\n\nSit down. Tea?\n").said == ["Sit down.", "Tea?"]); #expect(rules.read("I'm tired\nSit down.\nMore").means == "I'm tired"); #expect(!rules.read("x\nSit down. Tea.").isWhole); #expect(rules.read("").said == [])
        #expect(rules.isEcho("You forgot your umbrella?", of: "I forgot my umbrella on the bus") && !rules.isEcho("Buy a new umbrella tomorrow.", of: "I forgot my umbrella on the bus") && !rules.isEcho("Go and look again.", of: "I forgot my umbrella") && !rules.isEcho("Sit.", of: ""))
        #expect(rules.straight("तिमी भोक लाग्यो? केही खाऊ।", after: "x") == "तिमीलाई भोक लाग्यो? केही खाऊ।"); #expect(rules.straight("आज म धेरै जाडो लाग्यो।", after: "x") == "आज मलाई धेरै जाडो लाग्यो।"); #expect(rules.straight("मलाई भोक लाग्यो।", after: "x") == "मलाई भोक लाग्यो।"); #expect(rules.straight("म घर गएँ, भोक लाग्यो।", after: "x") == "म घर गएँ, भोक लाग्यो।")
        #expect(rules.straight("होइन, म गाडीमा मात्र चढेको छु।", after: "गाडी चलाउनुभएको छ?") == "म गाडीमा मात्र चढेको छु।" && rules.straight("हो, त्यही हो।", after: "यो तपाईंको हो?") == "हो, त्यही हो।" && rules.straight("हो।", after: "छ?") == "हो।" && rules.straight("अदुवा किनें।", after: "") == "अदुवा किनेँ।")
        #expect(!rules.faults("झगडा कोसँग?", after: []).contains { $0.what.hasPrefix("too low") })
        #expect(["अँ घुम्नु गएको।", "भेट्नु जाऊ, काम गर्नु पर्छ।", "सानु जान्छ।", "हरि जित्यो, म हारेँ।", "हरि आयो।", "छिटो दौडिएको हुन्छ।", "खाएको हुन्छ र?"].map { rules.straight($0, after: "x") } == ["अँ घुम्न गएको।", "भेट्न जाऊ, काम गर्नु पर्छ।", "सानु जान्छ।", "हरिले जित्यो, म हारेँ।", "हरि आयो।", "छिटो दौडिएको होला।", "खाएको हुन्छ र?"])
        #expect([("क्रिकेट हेरिरहेको छ।", "बुवा कहाँ हुनुहुन्छ?"), ("पानी परिरहेको छ।", "बुवा कहाँ हुनुहुन्छ?"), ("क्रिकेट हेरिरहेको छ।", "भाइ कहाँ छ?")].map { rules.straight($0.0, after: $0.1) } == ["क्रिकेट हेरिरहनुभएको छ।", "पानी परिरहेको छ।", "क्रिकेट हेरिरहेको छ।"])
        #expect(["हाकिमलाई बिरामी छु भनेँ", "मालिक आउनुभयो"].map { rules.straight("मालिकले के भने?", after: $0) } == ["हाकिमले के भने?", "मालिकले के भने?"])
        #expect(rules.faults("मैले। त्यहाँ डाक्टर भेटियो।", after: []).contains { $0.what == "who, and not what" } && !rules.faults("मैले गरेँ।", after: []).contains { $0.what == "who, and not what" })
    }
    /// A model that says what it's told to, one thing after the other, a few letters at a time. What `said` wrote behind a line is how the small model says it, sentence by sentence.
    actor Told: Mind {
        var lines: [String], asked: [String] = [], loaded: [Request] = [], nepali: [String: String] = [:], isSensing: Bool, meant: [String: [Float]] = [:]
        init(_ l: [String], isSensing: Bool = false) {
            self.isSensing = isSensing; lines = []; for x in l { let p = x.components(separatedBy: "\u{1}"); lines.append(p[0]); if p.count > 1 { let w = p[0].components(separatedBy: "\n"), en = TalkRules.sentences(TalkRules.shared.spoken(w.count > 2 ? String(w[2].dropFirst(3)) : w[1])), ne = p[1].components(separatedBy: "|"); for (a, b) in zip(en, ne) { nepali[a] = b } } }
        }
        func write(_ r: Request, seed: Int) async throws -> String { asked.append(r.messages.last!.text); return lines.isEmpty ? "" : lines.removeFirst() }
        func load(_ r: Request) async throws { loaded.append(r) }
        func nepali(_ english: String) async throws -> [String] { (nepali[english] ?? "छ।").components(separatedBy: "/") }
        /// Lines are alike when they share letters. That's enough to see that the numbers are asked for and kept.
        func means(_ m: [String: [Float]]) { meant = m }
        func sense(_ t: String) async -> [Float]? { if !meant.isEmpty { return meant.first { t.hasSuffix(": " + $0.key) }?.value }; guard isSensing else { return nil }; var v = [Float](repeating: 0, count: 768); for c in t.unicodeScalars { v[Int(c.value) % 768] += 1 }; return v }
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
    /// Nobody had time to think of a line: then one is there for whatever the talk makes room for, another one each time, and the model goes on from it.
    @MainActor @Test func thereIsAlwaysALineToBeginWith() async throws {
        let c = TalkCourse.shared; for k in c.order where c[k]!.with == nil { #expect(c.firsts[k]?.count == c[k]!.topics.count, "\(k)") }
        let p = rules.places[0], m = Told([said("I slept well.", "राम्रो सुतेँ।", means: "how are you")]), t = FreeTalk(p, mind: m); #expect(t.lastLine == nil)
        let l = try #require(t.beginAtOnce()); #expect(l.ne == c.firsts[t.room!]![0][0]); #expect(!l.ro.isEmpty); #expect(t.lastLine == l); #expect(await m.loaded.isEmpty); #expect(await m.asked.isEmpty); #expect(t.beginAtOnce() == nil)
        try await t.settle(); #expect(await m.loaded.last!.messages.last!.text.contains(l.en)); #expect(try await t.answer("कस्तो हुनुहुन्छ?").line.ne == "राम्रो सुतेँ।")
        var h = t.close(); #expect(FreeTalk(p, home: h, mind: m).beginAtOnce()?.ne != l.ne); h.bonds[p.person] = "my mother"
        let day = try await FreeTalk(p, home: h, mind: Told(["I bought ginger.\nI paid the milk bill."])).thinkOfTheDay(); #expect(day.members[p.person]?.days.values.first?.count == 2)
    }
    /// A first line that doesn't come back as what it was meant to be isn't said.
    @MainActor @Test func anOddFirstLineIsNeverHeard() async throws {
        let odd = "How much sweet turmeric did I buy? (It's slightly odd.)", m = Told(["I bought ginger."] + (0..<3).flatMap { _ in [said("I bought sweet ginger.", "मीठो बेसार कति किनेँ।"), odd] }), t = talk(m), l = try await t.begin()
        #expect(rules.places[0].opens.contains(l)); #expect(t.turns.map(\.text) == [l.ne]); #expect(await m.loaded.last!.messages.contains { $0.text.contains(l.en) })
    }
    @MainActor @Test func aReplyThatHarpsOnOneThingIsWrittenAgain() async throws {
        let m = Told([said("Fix the radio first.", "पहिले रेडियो मिलाऊ।", means: "I'm tired"), said("That radio needs a wire.", "त्यसलाई तार चाहिन्छ।", means: "I'm learning to swim"), said("Maybe the radio helps.", "सायद रेडियोले मद्दत गर्छ।"), said("Whose dog is it?", "कसको कुकुर हो त्यो?")]), t = talk(m)
        for l in ["थाकेँ", "पौडी सिक्दै छु"] { _ = try await t.answer(l) }; #expect(try await t.answer("कुकुर भुक्छ").line.en == "Whose dog is it?"); #expect(await m.asked.last!.contains("Not about radio again"))
    }
    private func said(_ en: String, _ ne: String, means: String = "x") -> String { "\(means)\n\(en)\u{1}\(ne)" }
    @MainActor private func talk(_ m: any Mind) -> FreeTalk { FreeTalk(rules.places[0], mind: m) }

    @MainActor @Test func theFirstSentenceIsThereBeforeTheRest() async throws {
        let m = Told([said("Come in. The food is ready.", "भित्र आऊ।|खाना तयार छ।", means: "I'm home")]), t = talk(m); var first: [Line] = []
        let r = try await t.answer("म आइपुगेँ") { first.append($0) }
        #expect(first.map(\.ne) == ["भित्र आऊ।"]); #expect(first[0].en == "Come in."); #expect(r.line.en == "Come in. The food is ready."); #expect(r.line.ne == "भित्र आऊ। खाना तयार छ।"); #expect(t.turns.count == 2); #expect(t.records.last?.means == "I'm home"); #expect(t.records.last?.first != nil)
    }
    @MainActor @Test func aPoorReplyIsWrittenAgain() async throws {
        let m = Told([said("Chew. Chew now.", "मिर्चौटी खुन्दाल।|खाऊ।"), said("Sit down. Eat.", "ल बस।|खाना खाऊ।")]), t = talk(m); var first: [Line] = []
        let r = try await t.answer("भोक लाग्यो") { first.append($0) }
        #expect(first.map(\.ne) == ["ल बस।"]); #expect(r.line.ne == "ल बस। खाना खाऊ।"); #expect(t.records.last?.tries == 2); #expect(await m.asked.last!.hasPrefix("again: भोक लाग्यो")); #expect(await m.asked.last!.hasSuffix("(Say it another way.)"))
    }
    /// The model writes its Nepali itself, and that's what is said. With a heavy fault in it the small model says the same thing.
    @MainActor @Test func itSaysItsOwnNepali() async throws {
        let r = { [rules] in rules.read($0) }, whole = "1. I'm home\n2. \"हुन्छ, बस न\"\n3. Okay, sit down."
        #expect(r("1. I'm home").said.isEmpty && r("1. I'm home\n2. हुन्छ, ब").said.isEmpty && r(whole).said.isEmpty && !r(whole).isWhole); let a = r(whole + "\n"); #expect(a.said == ["Okay, sit down."] && a.own == "हुन्छ, बस न।" && a.means == "I'm home" && a.isWhole)
        #expect(["2. ल। (हाँस्दै)", "2. *बस*.", "2. बस?"].map { r("1. x\n\($0)\n3. Sit.\n").own } == ["ल।", "बस।", "बस?"]); let other = "1. I'm home\n2. Sit down. Tea?\n3. बस न, चिया खान्छौ?"; #expect(r("1. I'm home\n2. Sit down. Tea?\n").said.isEmpty && r(other).said.isEmpty); #expect(r(other + "\n").own == "बस न, चिया खान्छौ?" && r(other + "\n").said == ["Sit down. Tea?"])
        #expect(r("I'm home\nSit down. Tea?\n").own.isEmpty && rules.read("1. I'm home\n2. Sit down. Tea?", isOver: true).said == ["Sit down.", "Tea?"])
        #expect(["You said \"It's cold\" (to me).", "You asked \"Is there tea?\"", "I said no.", "You bought it.", "Are you asking if I ate?"].map { r("1. \($0)\n2. Ok.\n3. ल।\n").means } == ["It's cold.", "Is there tea?", "I said no.", "You bought it.", "I ate?"])
        let m = Told(["1. I'm home\n2. ल, बस न।\n3. Sit down.", "1. I'm hungry\n2. मिर्चौटी खुन्दाल।\n3. Eat something.\u{1}केही खाऊ न।"]), t = talk(m); #expect(try await t.answer("म आएँ").line.ne == "ल, बस न।"); let e = try await t.answer("भोक लाग्यो"); #expect(e.line.ne == "केही खाऊ न।" && e.line.en == "Eat something."); #expect(t.records.last?.tries == 1)
    }
    /// What's wrong after the first sentence isn't said.
    @MainActor @Test func aPoorSecondSentenceIsLeftOut() async throws {
        let t = talk(Told([said("Come in. Sit.", "भित्र आऊ।|मिर्चौटी खुन्दाल।")])); #expect(try await t.answer("म आएँ").line.ne == "भित्र आऊ।")
    }
    @MainActor @Test func whenTheModelGivesNothingTheTalkIsAsItWas() async {
        let t = talk(Told([])); t.open(rules.places[0].opens[0])
        await #expect(throws: (any Error).self) { try await t.answer("के गर्दै हुनुहुन्छ?") }; #expect(t.turns.count == 1); #expect(t.records.isEmpty)
    }
    /// Of two ways without a fault the likelier one is said, unless it's far from what was meant and the other clearly nearer.
    @MainActor @Test func theWayThatKeepsTheMeaning() async throws {
        let en = "I think it's brave.", off = "मलाई त राम्रो लाग्छ।", on = "मलाई त साहसी लाग्छ।"
        for (a, b, best) in [([0.7, 0.71414] as [Float], [0.8, 0.6] as [Float], on), ([0.7, 0.71414], [0.72, 0.69397], off), ([0.85, 0.52678], [0.95, 0.31225], off)] {
            let m = Told([said(en, off + "/" + on)]); await m.means([en: [1, 0], off: a, on: b]); let t = FreeTalk(rules.places[0], mind: m); #expect(try await t.answer("साथीले जागिर छोडी").line.ne == best)
        }
        #expect([("कति टाढासम्म गयो?", "How far did you go?"), ("कति टाढासम्म गयौ?", "How far did you go?"), ("कुन कुकुर चाहिन्छ?", "Which dog do you want?"), ("छोरा कहाँ गयो?", "Where did your son go?")].map { rules.faults($0.0, after: [], english: $0.1).contains { $0.what.hasPrefix("not about them") } } == [true, false, false, false])
        #expect([("Take medicine.", "औषधि खानु हुँदैन"), ("Don't listen.", "न सुन्नु न"), ("Don't hurry.", "हतार नगर"), ("Don't hurry.", "हतार गर"), ("See if it's there.", "हेर त छ कि छैन"), ("No, that's too much.", "त्यो त धेरै हुन्छ"), ("Come home.", "घर आऊ न"), ("Three days?", "तीन दिन")].map { rules.isOpposite($0.0, $0.1) } == [true, false, false, true, false, false, false, false])
        let m = Told([said(en, off + "/" + on)]); #expect(try await FreeTalk(rules.places[0], mind: m).answer("साथीले जागिर छोडी").line.ne == off) // nothing to compare with
    }
    /// Said in a few ways, the one without a fault is taken: she doesn't call her own child तपाईं.
    @MainActor @Test func theWayWithoutAFaultIsSaid() async throws { #expect(try await talk(Told([said("Sit down.", "बस्नुहोस्।/बस न।")])).answer("म आएँ").line.ne == "बस न।") }
    /// "Whom did you lose to?" isn't "Yes, I lost": then it's read again.
    @MainActor @Test func aQuestionIsNoAnswer() async throws {
        let m = Told([said("Who played?", "कसले खेल्यो?", means: "Yes, I lost."), said("Hari uncle won.", "हरि अंकलले जित्यो।", means: "Whom did you lose to?")]), r = try await talk(m).answer("कोसँग हार्नुभयो?")
        #expect(r.line.en == "Hari uncle won." && r.line.ne == "हरि अंकलले जित्नुभयो।"); #expect(await m.asked.last!.contains("Their line is a question"))
    }
    /// Asked to close the window, they don't tell the learner to close it.
    @Test func whatALineAsksOfThem() {
        #expect(["झ्याल बन्द गरिदिनुस् न।", "ढोका लगाउनुहोस्", "चिया बनाइदिऊँ?", "पानी खानुहुन्छ?", "के गरूँ?", "के खानुहुन्छ?", "अलि बिस्तारै भन्नुस् न", "म आउँछु।", "ल, अब जानुपर्छ।", "पछि भेटौँला", "भोलि डाक्टरकहाँ जानुपर्छ", "म बजार जान्छु", "खाना पाक्यो?"].map { l in rules.file.acts.firstIndex { $0[1] == rules.act(l) } } == [0, 0, 1, 2, nil, nil, nil, nil, 4, 4, nil, nil, 5])
        // Their dog's name stays a name.
        let dog = [TalkTurn(learner: "हाम्रो घरमा कुकुर छ, नाम टाइगर"), TalkTurn(reply: "ठुलो छ?", means: "Your house has a dog, named Tiger.", english: "Is it big?")]
        #expect(TalkRules.names(dog) == ["Tiger": "टाइगर"]); #expect(["बाघ ठुलो छ?", "टाइगर ठुलो छ?", "टाइगरलाई के मन पर्छ?"].map { n in rules.faults(n, after: dog, english: "Tiger is big?").contains { $0.what.hasPrefix("another name") } } == [true, false, false])
        #expect(TalkRules.names([TalkTurn(learner: "काठमाडौँ गएँ"), TalkTurn(reply: "", means: "I went to Nepal.", english: "")]).isEmpty)
        // Hari isn't a cat, but "it's good" and "Tiger's sleeping" belong to nobody.
        let whose = { [rules] (n: String, e: String) in rules.faults(n, after: [], english: e).contains { $0.what == "whose is it?" } }
        #expect(whose("हरि बिरालो हो।", "It's Hari's cat.") && !whose("हरिको बिरालो हो।", "It's Hari's cat.") && !whose("राम्रो छ।", "It's good.") && !whose("टाइगर सुतिरहेको छ।", "Tiger's sleeping.") && !whose("मेरो घर।", "Your son's house."))
    }
    /// The button "How do I say…": the word itself, and never "ask your father". To an elder nobody says तिमी.
    @MainActor @Test func howDoISay() async throws {
        #expect(["How do I say \"expensive\"?", "How do you say \"I'm tired\"?", "how do I say help me in Nepali", "What's the Nepali word for window?", "म आएँ"].map(rules.howTo) == ["expensive", "I'm tired", "help me", "window", nil])
        let m = Told([said("Eat.", "खाना खाऊ।", means: "I'm hungry")]), t = talk(m); #expect(try await t.answer("How do I say \"expensive\"?").line == Line(ne: "महँगो", ro: Sounds.latin("महँगो"), en: "expensive")); #expect(await m.asked.isEmpty)
        #expect(t.home.memory.all.isEmpty); #expect(t.turns.count == 2); #expect(try await t.answer("भोक लाग्यो").line.ne == "खाना खाऊ।")
    }
    /// It teaches only from checked lines: with none for it, nobody makes one up. And a slip gets the checked line beside it, not a model's.
    @MainActor @Test func itTeachesOnlyCheckedLines() async throws {
        let c = Checked.shared; #expect(c.all.count > 300)
        #expect(["are you well?", "I'm tired", "window", "honey bee keeper", ""].map { c.line(for: $0, nil, rules)?.ne } == ["सन्चै हुनुहुन्छ?", "थकाइ लाग्यो।", "झ्याल", nil, nil]); #expect(c.meaning(of: "महँगो")?.en == "expensive")
        #expect(["what does महँगो mean?", "महँगो भनेको के हो?", "window लाई नेपालीमा के भन्छन्?"].map { rules.asksMeaning($0) ?? rules.howTo($0) } == ["महँगो", "महँगो", "window"]); #expect(rules.asksMeaning("आमाले भनेको कुरा के हो?") == nil)
        // The 69 lines the owner passed on 29 and 31 December, each for every way it's asked, and never for the near miss.
        let asked: [(String, [String])] = [("को आएको?", ["who came?"]), ("सबै ठिक छ?", ["is everyone all right?"]), ("हामी चार जना छौँ।", ["there are four of us"]), ("ल्याइदिनुस् न।", ["could you bring it, please"]), ("शनिबार जाऊँ न।", ["let's go on Saturday"]), ("पछि फोन गर्छु भनिदिनुस् है।", ["tell them I'll call later, okay?"]), ("बिहान छ बजे उठ्छु।", ["I get up at six"]), ("त्यसपछि घर आयौँ।", ["then we came home"]), ("केही चाहिँदैन।", ["I don't need anything"]), ("बिग्रियो।", ["it's broken"]), ("पानी परेन भने जाऊँ।", ["let's go if it doesn't rain"]), ("कहिल्यै गएको छैन।", ["I've never been there"]), ("तपाईंलाई के लाग्छ?", ["what do you think?"]), ("दुवै राम्रो छ।", ["both are good"]), ("सिधै जानुस्।", ["go straight on"]), ("फोटो खिचौँ।", ["let's take a photo"]), ("सानोमा धेरै खेल्थेँ।", ["I played a lot when I was small"]), ("हजुर?", ["what was that?", "what did you say?"]), ("त्यो भनेको के हो?", ["what does that mean?"]), ("यसलाई नेपालीमा के भन्छ?", ["what do you call this?"]), ("बुझेँ।", ["I understand", "got it"]), ("बिर्सेँ।", ["I forgot"]), ("हो र?", ["really?"]), ("किन?", ["why?"]), ("कस्तो लाग्यो?", ["how did you like it?", "how was it?"]), ("उहाँ को हुनुहुन्छ?", ["who is that?", "who are they?"]), ("कहाँ बस्नुहुन्छ?", ["where do you live?"]), ("के काम गर्नुहुन्छ?", ["what do you do?", "what work do you do?"]), ("म गर्छु।", ["I'll do it"]), ("म ल्याइदिन्छु।", ["I'll bring it", "I'll get it for you"]), ("सक्दिनँ।", ["I can't"]), ("मलाई जान मन छ।", ["I want to go", "I'd like to go"]), ("म गइनँ।", ["I didn't go"]), ("खाइसकेँ।", ["I've already eaten"]), ("चिन्ता नगर्नुस्।", ["don't worry"]), ("टेन्सन नलिनुस्।", ["don't stress"]), ("बिस्तारै ठीक हुन्छ।", ["it'll get better", "it'll be fine"]), ("भोलि मिल्दैन।", ["tomorrow doesn't work"]), ("आउँछु होला।", ["I'll probably come"]), ("अब जानुपर्छ।", ["I have to go now", "I have to go"]), ("उहाँले आउँछु भन्नुभयो।", ["they said they're coming"])]
        for (ne, ways) in asked + [("धन्यवाद।", ["thank you", "thanks"]), ("भोक लाग्यो।", ["I'm hungry"]), ("तिर्खा लाग्यो।", ["I'm thirsty"]), ("निद्रा लाग्यो।", ["I'm sleepy"]), ("अलि बिस्तारै भन्नुस् न।", ["please speak slowly", "slowly, please"]), ("फेरि भन्नुस् न।", ["say that again", "can you repeat that?"]), ("कति हो?", ["how much is it?", "how much is this?"]), ("एकछिन है।", ["wait a moment", "one moment"]), ("ढिलो भयो, सरी है।", ["sorry I'm late"]), ("भोलि भेटौँला।", ["see you tomorrow"]), ("आफ्नो ख्याल राख्नुस् है।", ["take care"]), ("तपाईंको याद आयो।", ["I missed you"]),
            ("कति बज्यो?", ["what time is it?"]), ("टाउको दुख्यो।", ["my head hurts"]), ("मलाई सन्चो छैन।", ["I'm sick"]), ("आज जाडो छ।", ["it's cold today"]), ("बाटोमा छु।", ["I'm on my way"]), ("घर आउँदै छु।", ["I'm coming home"]), ("खाना मिठो छ।", ["the food is delicious", "the food is good"]), ("अलि थप्नुस् न।", ["a little more, please"]), ("भो, पुग्यो।", ["no thank you"]), ("बाथरुम कता छ?", ["where is the bathroom?"]), ("कहाँ हुनुहुन्छ?", ["where are you?"]), ("ल, पछि भेटौँला।", ["goodbye", "see you later"]), ("म सघाऊँ?", ["can I help?"]), ("बस्नुस् न।", ["sit down", "have a seat"]), ("जाऊँ।", ["let's go"]), ("भेटेर खुसी लाग्यो।", ["nice to meet you"])] {
            for w in ways { #expect(c.line(for: w, nil, rules)?.ne == ne, "\(w)"); #expect(rules.howTo("How do I say \(w)").flatMap { c.line(for: $0, nil, rules)?.ne } == ne, "how do I say \(w)") }
        }
        // What it teaches, it also has to follow: "what does that mean?" asks about her last line, and not for the word "that".
        #expect(["त्यो भनेको के हो?", "त्यो भनेको के हो", "त्यसको मतलब के हो?", "के रे?", "आमा, के रे?", "हजुर?", "what does this mean?"].allSatisfy { rules.isLost($0) && rules.asksMeaning($0) == nil && rules.howTo($0) == nil })
        #expect(["हजुर", "हजुर, खाएँ", "हरि आयो के रे", "त्यो के हो?", "महँगो भनेको के हो?"].allSatisfy { !rules.isLost($0) }); #expect(rules.howTo("यसलाई नेपालीमा के भन्छ?") == nil && rules.asksMeaning("यसलाई नेपालीमा के भन्छ?") == nil)
        #expect(c.meaning(of: "के रे?") == nil) // to an elder "what was that?" is हजुर?; के रे? is only understood
        let help = try #require(c.all.first { $0.ne == "म सघाऊँ?" }), near = FamilyMemory.numbers(Data(base64Encoded: help.v)!) // as near as can be, and still not the same question
        #expect(c.line(for: "could I help out?", near, rules)?.ne == "म सघाऊँ?"); #expect(c.line(for: "can you help me?", near, rules)?.ne != "म सघाऊँ?")
        let up = try #require(c.all.first { $0.ne == "बिहान छ बजे उठ्छु।" }), then = FamilyMemory.numbers(Data(base64Encoded: up.v)!); #expect(c.line(for: "I wake up at six", then, rules)?.ne == up.ne); #expect(c.line(for: "I get up at seven", then, rules) == nil && c.line(for: "I get up at 7", then, rules) == nil)
        // तपाईं, त्यो and तरकारी begin like तँ in the plain spelling and were held back for it; what's only said to someone younger still is.
        #expect(["what's your name?", "What's that?", "vegetables", "flower", "Have you eaten?", "did you go to school?", "where you are"].map { c.line(for: $0, nil, rules)?.ne } == ["तपाईंको नाम के हो?", "त्यो के हो?", "तरकारी", "फूल", "खाना खानुभयो?", nil, nil])
        #expect(["तपाईंलाई", "तिर्खा", "तँलाई", "तिम्रो"].map { rules.faults($0, after: [], says: "2h").contains { $0.what == "says तिमी" } } == [false, false, true, true])
        #expect(["are you hungry?", "I'm not hungry", "don't say that again"].allSatisfy { c.line(for: $0, nil, rules) == nil })
        let m = Told([]), t = talk(m); await #expect(throws: FreeTalk.Trouble.unchecked) { try await t.answer("How do I say \"my bees are angry\"?") }; #expect(t.turns.isEmpty); #expect(await m.asked.isEmpty)
        let r = try await t.answer("What does महँगो mean?"); #expect(r.isLesson && r.line.en == "expensive")
        let s = talk(Told([said("Rest a little.", "अलिक आराम गर।", means: "I'm tired"), said("Good.", "राम्रो।", means: "I bought potatoes")])), a = try await s.answer("म आज थाक्यो"); #expect(a.better?.ne == "थकाइ लाग्यो।"); #expect(!a.isLesson); #expect(try await s.answer("मैले आलु किन्यो").better == nil)
    }
    /// Of their husband or wife they speak with respect.
    @Test func eldersAreSpokenOfWithRespect() {
        #expect(["बुवा क्रिकेट हेर्यो।", "बुवा क्रिकेट हेर्नुभयो।", "बुवाको चस्मा हरायो।", "आमाले बनाएको अचार बिग्रियो।", "आमा, यो बिग्रियो।"].map { rules.faults($0, after: []).contains { $0.what.hasPrefix("no respect") } } == [true, false, false, false, false])
    }
    /// The same misses as in Python, and an answer that misses is written again before anybody hears it.
    @MainActor @Test func anAnswerHasToAnswer() async throws {
        for x in f.misses { #expect(rules.miss(x[0], x[1]) ?? "" == x[2], "\(x)") }
        let m = Told([said("Aama made good food.", "आमाले मिठो बनायो।", means: "Did you eat?"), said("Yes, I ate.", "अँ खाएँ।", means: "Did you eat?")]), t = talk(m); var first: [String] = []
        #expect(try await t.answer("खाना खानुभयो?") { first.append($0.en) }.line.ne == "अँ खाएँ।"); #expect(!first.contains("Aama made good food.")); #expect(await m.asked.last!.hasSuffix("(They asked whether it's so: begin with yes or no.)"))
    }
    /// The same as in Python, and when the big model's Nepali says something else, the small model's line is heard.
    @Test func theNepaliSaysWhatWasMeant() { for x in f.saysIt { #expect(rules.saysElse(x[0], x[1]) ?? "" == x[2], "\(x)") }; #expect(rules.straight("राम्रो भयो नि, आमा।", after: "मैले गरेँ।", english: "Good.") == "राम्रो भयो नि।"); #expect(rules.straight("सार्ेर हेरेँ नि।", after: "के भयो?", english: "I moved it and looked.") == "सारेर हेरेँ नि।") }
    /// "You bought a guitar?" isn't an answer.
    @MainActor @Test func theirOwnLineIsNoAnswer() async throws {
        let m = Told([said("You bought a guitar?", "गितार किन्यौ?", means: "I bought a guitar"), said("Play me an old song.", "पुरानो गीत बजाऊ न।", means: "I bought a guitar")]), t = talk(m); var first: [Line] = []
        #expect(try await t.answer("मैले गितार किनेँ") { first.append($0) }.line.en == "Play me an old song."); #expect(!first.map(\.en).contains("You bought a guitar?")); #expect(await m.asked.last!.hasSuffix("(That's only what they said. What do you say to it?)"))
    }
    /// They went on after a pause: the answer to the first half never happened, and the model forgets it too.
    @MainActor @Test func anAnswerThatNobodyHeardIsTakenBack() async throws {
        let m = Told([said("Come in.", "भित्र आऊ।"), said("A bike?", "बाइक?", means: "I want a bike"), said("Which colour?", "कुन रङ?", means: "I want a red bike")]), t = talk(m)
        _ = try await t.answer("म आएँ"); let was = t.home; _ = try await t.answer("मलाई बाइक"); t.takeBack(); #expect(t.home == was); #expect(t.turns.count == 2 && t.records.count == 1); t.takeBack(); #expect(t.turns.count == 2)
        _ = try await t.answer("मलाई बाइक चाहियो रातो"); #expect(await m.asked.last!.hasPrefix("again: मलाई बाइक चाहियो")); #expect(t.home.memory.all.filter { $0.by == "them" }.map(\.ne) == ["म आएँ", "मलाई बाइक चाहियो रातो"])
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
    /// Three visits: she remembers every line as it was said, her days differ, and he knows only what she passed on.
    @MainActor @Test func eachRemembersOnlyWhatTheyWereTold() async throws {
        let c = cal, d1 = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 19))!, d2 = d1.addingTimeInterval(86400), aama = rules.places.first { $0.person == "aama" }!, buwa = rules.places.first { $0.person == "buwa" }!
        let m = Told(["I dried chillies.\n- I swept the yard.\nI slept too long.", said("I milked the moon.", "छतमा चिसो छ।", means: "nothing yet"), "It's cold on the roof.", said("It's cold on the roof.", "छतमा चिसो छ।", means: "nothing yet"), "It is cold on the roof. (It's normal.)", said("Play something.", "ल बजाऊ त।", means: "I bought a guitar"), said("Is he strict?", "कडा छन्?", means: "I'm afraid of the boss"), "1"], isSensing: true)
        let t = FreeTalk(aama, mind: m, calendar: c, now: { d1 })
        #expect(try await t.begin().en == "It's cold on the roof."); #expect(t.turns.count == 1); #expect(t.records.isEmpty); #expect(await m.asked.contains { $0.hasPrefix("again: ") && $0.hasSuffix("(Something else.)") })
        _ = try await t.answer("मैले गितार किनेँ"); #expect(t.home.memory.all.map(\.ne) == ["मैले गितार किनेँ", "ल बजाऊ त।"]); _ = try await t.answer("हाकिमसँग डर लाग्छ")
        _ = t.close(); #expect(t.home.owed.count == 1); #expect(t.home.memory.bare.count == 4); let home = try await t.remember(); #expect(home.owed.isEmpty); #expect(home.memory.bare.isEmpty)
        #expect(home.members["aama"]?.days["2026-12-26"] == ["I dried chillies.", "I swept the yard."]); #expect(home.memory.all.filter { $0.knows.contains("buwa") }.map(\.ne) == ["मैले गितार किनेँ"])
        #expect(home.head("aama", d2, c) == Head(when: "Sunday, 27 December, evening"))
        #expect(home.dayRequest("aama", d2, rules, c) != nil); #expect(home.dayRequest("aama", d1, rules, c) == nil)
        // the next day: her own words come back, he has it from her, and what nobody told him he doesn't know
        let hers = Told([said("You did.", "किन्यौ।"), said("I don't know.", "थाहा छैन।")]), a = FreeTalk(aama, home: home, mind: hers, calendar: c, now: { d2 }); _ = try await a.answer("गितार बिग्रियो"); #expect(await hers.asked.last!.contains("They told you (yesterday): \"मैले गितार किनेँ\"")); #expect(await !hers.asked.last!.contains("हाकिम"))
        _ = try await a.answer("मेरो जहाज कहिले उड्छ?"); #expect(await hers.asked.last!.contains(Recall.shared.file.nothing)); #expect(await hers.loaded.allSatisfy { !$0.system.contains("गितार") })
        // asked about her own day she has it at hand, and never "nothing was told"; asked what they said, she gets what they said, not what they asked
        let own = Told([said("I swept.", "आँगन बढारेँ।"), said("A guitar.", "गितार।"), said("I ate rice.", "भात खाएँ।")]), o = FreeTalk(aama, home: home, mind: own, calendar: c, now: { d1 }); _ = try await o.answer("तपाईंले आज के गर्नुभयो?"); #expect(await own.asked.last!.contains("today: I dried chillies. / today: I swept the yard."))
        _ = try await o.answer("मैले के भनेको थिएँ, सम्झना छ?"); #expect(await own.asked.last!.contains("मैले गितार किनेँ")); #expect(await !own.asked.last!.contains("के गर्नुभयो")); _ = try await o.answer("तपाईंले हिजो के खानुभयो?"); #expect(await !own.asked.last!.contains(Recall.shared.file.nothing))
        // two hours at the bank bring up no story of his way to school, a question about it does
        let bank = Told([said("That's long.", "धेरै भयो।"), said("Two hours.", "दुई घण्टा।")], isSensing: true), q = FreeTalk(buwa, mind: bank, calendar: c, now: { d1 }); _ = try await q.answer("आज बैंकमा दुई घण्टा लाइन बसेँ"); #expect(await !bank.asked.last!.contains("walked two hours"))
        _ = try await q.answer("स्कुल जान दुई घण्टा हिँड्नुहुन्थ्यो?"); #expect(await bank.asked.last!.contains("walked two hours"))
        // the neighbour comes by for tea, which is no answer to a walk in the tea garden
        let tea = Told([said("No, I'm busy.", "हैन, काममा छु।")], isSensing: true); _ = try await FreeTalk(aama, mind: tea, calendar: c, now: { d1 }).answer("चिया बगान घुम्न मन लाग्छ तपाईंलाई?"); #expect(await !tea.asked.last!.contains("Mina"))
        #expect([("आमा आज के गर्नुभयो", "aama"), ("बुवाले आज के गर्नुभयो?", "aama"), ("कमला सानिमाले के भन्नुभयो?", "buwa"), ("अहिले के गर्दै हुनुहुन्छ?", "buwa")].map { Recall.shared.isAboutThem($0.0, $0.1) } == [true, false, false, true])
        let his = Told([said("From Aama.", "आमाले।"), said("No.", "छैन।")]), b = FreeTalk(buwa, home: home, mind: his, calendar: c, now: { d2 }); _ = try await b.answer("गितार बजाऊँ?"); #expect(await his.asked.last!.contains("Aama told you (yesterday) what they had said: \"मैले गितार किनेँ\"")); _ = try await b.answer("हाकिम रिसाए"); #expect(await !his.asked.last!.contains("डर"))
        var h = home; h.forget("aama"); #expect(h.isEmpty); #expect(FreeTalk(buwa, home: h, mind: m).home == h)
        #expect(try JSONDecoder().decode(Household.self, from: JSONEncoder().encode(home)) == home)
    }
    /// A talk makes room for one thing. The person has only its English topic on their mind, what the learner manages alone is noticed, and one sentence says so afterwards.
    @MainActor @Test func aTalkMakesRoomForOneThing() async throws {
        let c = cal, d = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 19))!, aama = rules.places.first { $0.person == "aama" }!, buwa = rules.places.first { $0.person == "buwa" }!
        let m = Told([said("Good.", "राम्रो।"), said("I did.", "मैले खाएँ।"), said("It is.", "हो।"), said("I'll say it slowly.", "बिस्तारै भन्छु।"), said("Sit.", "बस।")] + (0..<4).map { _ in said("Good.", "राम्रो।") }), t = FreeTalk(aama, mind: m, calendar: c, now: { d }); try await t.settle()
        for l in ["मैले खाइसकेँ", "तपाईंले खाना खानुभयो?", "How do I say \"expensive\"?", "महँगो छ"] { _ = try await t.answer(l) }
        _ = try await t.answer("बुझिनँ", isTapped: true); _ = try await t.answer("भोक लाग्यो"); t.takeBack() // a button said it, and what was taken back was never said
        #expect(t.room == "ate"); let sent = await m.loaded.last!.system; #expect(sent.contains("You wonder whether they have eaten")); #expect(!sent.contains("खा")); #expect(await m.asked.allSatisfy { !$0.contains("wonder") })
        let g = t.close().growth; #expect(["ate", "askate", "shop", "repair", "state"].map(g.at) == [2, 2, 1, 0, 0]); #expect(g.n == 1 && g.last == "ate" && g.who == "aama"); #expect(t.close().growth == g)
        #expect(t.home.afterTalk() == "You managed to say you've eaten and ask if they've eaten, on your own for the first time. Next, try to say how you are.")
        // the next talk is about something else, and one in which nothing was new gets no sentence
        let u = FreeTalk(aama, home: t.home, mind: Told([said("Good.", "राम्रो।"), said("Sit.", "बस।"), said("Eat.", "खाऊ।")] + (0..<4).map { _ in said("Good.", "राम्रो।") }), calendar: c, now: { d }); try await u.settle(); for l in ["हजुर", "हो", "मैले खाइसकेँ"] { _ = try await u.answer(l) }
        #expect(u.room == "well"); #expect(u.close().afterTalk() == nil); #expect(u.home.growth.at("ate") == 3); #expect(try JSONDecoder().decode(Household.self, from: JSONEncoder().encode(u.home)) == u.home)
        // what the two of them get ready for isn't the same thing
        let day = { ["I bought ginger.", self.said("I bought sweet ginger.", "मीठो अदुवा किनेँ।"), "I bought sweet ginger."] }, a = FreeTalk(aama, mind: Told(day()), calendar: c, now: { d }), h = try await a.thinkAhead(), b = FreeTalk(buwa, home: h, mind: Told(day()), calendar: c, now: { d }); _ = try await b.thinkAhead(); #expect(a.room == "ate" && b.room == "repair")
        let again = FreeTalk(aama, home: h, mind: m, calendar: c, now: { d }); #expect(again.beginAtOnce() != nil); #expect(again.room == "ate")
    }
    /// Twice without a way on, and there's a line that would answer what was just said. A beginner gets it the first time. Said after that, it's with help.
    @MainActor @Test func somebodyWhoIsStuckGetsALineToSay() async throws {
        let more = (0..<4).map { _ in said("Good.", "राम्रो।") }, aama = rules.places.first { $0.person == "aama" }!
        let t = FreeTalk(aama, mind: Told([said("Did you eat?", "खाना खायौ?"), said("Did you eat?", "खायौ त?")] + more)); try await t.settle(); #expect(t.offers().isEmpty)
        _ = try await t.answer("बुझिनँ"); #expect(t.offers().isEmpty); t.mark(.silent); #expect(t.offers().map(\.ne) == ["खाएँ।", "खाएको छैन।"]); #expect(t.offers().first?.en == "I ate, yes")
        _ = try await t.answer("खाएँ"); #expect(t.offers().isEmpty); #expect(t.close().growth.at("ate") == 1)
        let b = FreeTalk(aama, level: "beginner", mind: Told([said("It's cold.", "जाडो छ।")] + more)); try await b.settle(); b.mark(.silent); #expect(b.offers().map(\.ne) == ["खाएँ।", "खाएको छैन।"]) // nothing was asked, so it's what the talk makes room for
    }
    /// What build 22 kept is still there: its notes, what was passed on, a secret, and a talk that nobody had gone through.
    @Test func whatAnEarlierBuildKeptIsStillThere() throws {
        let old = #"{"bonds":{"aama":"my mother"},"calls":{},"members":{"aama":{"kept":[{"byLearner":true,"english":"They bought a guitar.","day":"2026-12-26"},{"byLearner":false,"english":"My sister may visit.","day":"2026-12-26"},{"byLearner":true,"english":"asked you to tell nobody: They're buying a bike","day":"2026-12-26"}],"days":{"2026-12-26":["I dried chillies."]},"talks":2}},"family":[{"from":"aama","english":"They bought a guitar.","day":"2026-12-26"}],"owed":[{"who":"buwa","turns":[{"isLearner":true,"text":"चेस खेलौँ"},{"isLearner":false,"text":"ल हुन्छ।","means":"Let's play chess","english":"Alright."}],"at":788000000}]}"#
        let h = try JSONDecoder().decode(Household.self, from: Data(old.utf8)).movedIn(rules, cal), m = h.memory.all; #expect(h.movedIn(rules, cal) == h); #expect(h.bonds["aama"] == "my mother"); #expect(h.members["aama"]?.days.count == 1)
        #expect(m.map(\.en) == ["They bought a guitar.", "My sister may visit.", "They're buying a bike", "Let's play chess", "Alright."]); #expect(m.filter { $0.knows.contains("buwa") }.map(\.en) == ["They bought a guitar.", "Let's play chess", "Alright."]); #expect(m[2].secret && m[0].via == "aama"); #expect(h.owed.first?.talk == m[3].talk)
        var gone = h; gone.forget("aama"); #expect(gone.memory.all.map(\.en) == ["Let's play chess", "Alright."]); gone.forget(); #expect(gone.isEmpty)
    }
    /// The same memories come up here as in tools/talk/memory.py, with the same numbers, and nobody is given what they don't know.
    @Test func theSameMemoriesComeUp() throws {
        struct K: Decodable { var id, en, ne, by, v: String, knows: [String], secret: Bool }; struct Q: Decodable { var line, who, v: String, words, found, own: [String], score: Double }; struct F: Decodable { var kept: [K], asked: [Q] }
        let f = try JSONDecoder().decode(F.self, from: Data(contentsOf: Bundle.module.url(forResource: "memory", withExtension: "json", subdirectory: "Fixtures")!)), r = Recall.shared; #expect(r.any.count == 60); #expect(["अर्को महिना सर्छौँ", "केही छैन", "को आयो", "आज कस्तो भयो", "छ?"].map(r.isQuestion) == [false, false, true, true, true]); #expect(["कपाल काटेँ, कस्तो देखियो?", "जागिर छोडौँ कि नछोडौँ?", "भोलि के पकाउने?", "मैले के बनाएको थिएँ?", "के किन्नुभयो?"].map(r.isAboutAView) == [true, true, true, false, false]); #expect(["अलि चर्को बोल्नुस् न, सुनिएन", "अलि बिस्तारै भन्नुस् न", "कमला सानिमाको फोन आयो? मैले त सुनिनँ"].map(rules.isLost) == [true, true, false])
        for q in f.asked {
            #expect(r.words(q.line) == q.words, "\(q.line)"); let v = FamilyMemory.numbers(Data(base64Encoded: q.v)!)
            let look = { (own: Bool) -> ([String], Double) in let k = f.kept.filter { $0.knows.contains(q.who) && (own ? !$0.by.isEmpty : $0.by != q.who) }, got = r.find(q.line, v, in: k.map { r.entry(FamilyMemory.Kept(ne: $0.ne, en: $0.en, by: $0.by, knows: $0.knows, day: "", talk: 0, secret: $0.secret, v: Data(base64Encoded: $0.v)!)) }, floor: own ? r.file.floor - 1.5 : nil); return (got.map { k[$0.at].id }, got.first?.score ?? 0) }
            let a = look(false); #expect(a.0 == q.found, "\(q.line)"); #expect(abs(a.1 - q.score) < 0.11, "\(q.line)"); #expect(look(true).0 == q.own, "\(q.line)")
        }
    }
    /// English into pieces, and the search for the best line.
    @Test func theSmallModelReadsTheSamePieces() throws {
        struct X: Decodable { let text: String, ids: [Int64]; init(from d: any Decoder) throws { var c = try d.unkeyedContainer(); text = try c.decode(String.self); ids = try c.decode([Int64].self) } }
        let s = Saying.shared; for x in try JSONDecoder().decode([X].self, from: Data(contentsOf: Bundle.module.url(forResource: "saying", withExtension: "json", subdirectory: "Fixtures")!)) { #expect(s.numbers(x.text) == x.ids, "\(x.text)") }
        // the first step likes 10 a little better than 11, but only 11 goes on well: the best whole line wins
        let next = { (last: [Int64], from: [Int64]) -> [Float] in last.flatMap { l -> [Float] in var p = [Float](repeating: -20, count: 40); switch l { case 2: p[10] = -0.6; p[11] = -0.8; case 10: p[12] = -5; case 11: p[13] = -0.1; case 13: p[2] = -0.1; case 12: p[2] = -1; default: p[2] = -3 }; return p } }
        #expect(s.best(next: next).first == s.text([11, 13]))
        #expect(s.best(most: 12) { l, _ in l.flatMap { _ in var p = [Float](repeating: -30, count: 40); p[10] = -0.1; p[2] = -4; return p } }.first == s.text([10, 10])) // the same word a third time is never tried
    }

    /// "Don't tell Buwa" is kept, and nothing from that talk is passed on, whatever the model would do.
    @MainActor @Test func aSecretStaysWhereItWasTold() async throws {
        let c = cal, d = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 19))!, aama = rules.places.first { $0.person == "aama" }!, buwa = rules.places.first { $0.person == "buwa" }!
        for l in ["मैले केही नभनेको", "आमाले भन्नुभयो"] { #expect(!rules.isHush(l)) }; #expect(rules.isHush("don't tell Dad"))
        let m = Told([said("A bike?", "बाइक?", means: "I'm buying a bike"), said("I won't.", "भन्दिनँ।", means: "nothing yet"), "1"]), t = FreeTalk(aama, mind: m, calendar: c, now: { d })
        _ = try await t.answer("म बाइक किन्दै छु"); _ = try await t.answer("बुवालाई नभन्नु है"); _ = t.close(); let home = try await t.remember()
        #expect(home.memory.all.filter(\.secret).map(\.ne) == ["म बाइक किन्दै छु", "बुवालाई नभन्नु है"]); #expect(!home.memory.all.contains { $0.knows.contains("buwa") })
        // another talk, and the same thing without a word about secrets: it still stays with her, the rest may be told
        let n = Told([said("When?", "कहिले?", means: "The bike costs a lot"), said("Good.", "राम्रो।", means: "I had many meetings today"), "12"]), u = FreeTalk(aama, home: home, mind: n, calendar: c, now: { d.addingTimeInterval(3600) })
        _ = try await u.answer("बाइक महँगो रहेछ"); #expect(await n.asked.last!.contains("It's a secret between you two")); _ = try await u.answer("आज मिटिङ धेरै भयो"); _ = u.close(); let after = try await u.remember(); #expect(after.memory.all.filter { $0.knows.contains("buwa") }.map(\.ne) == ["आज मिटिङ धेरै भयो"])
        let his = Told([said("What bike?", "कुन बाइक?")]), b = FreeTalk(buwa, home: after, mind: his, calendar: c, now: { d.addingTimeInterval(7200) }); _ = try await b.answer("बाइकबारे थाहा छ?"); #expect(await his.asked.last!.contains(Recall.shared.file.nothing)); #expect(await !his.asked.last!.contains("किन्दै"))
    }

    /// Nobody says namaste to family, and nobody keeps asking when someone comes.
    @Test func nobodyGreetsFamilyLikeATextbook() {
        for l in rules.places.flatMap({ $0.opens.map(\.ne) }) { #expect(!l.contains("नमस्ते")); #expect(!l.contains("कहिले आउ")) }
    }
}
