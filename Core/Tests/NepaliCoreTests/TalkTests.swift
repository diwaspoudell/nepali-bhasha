import Foundation
import Testing
@testable import NepaliCore

/// The app has to say, ask and throw out the same as tools/talk, where the talks were tried.
struct TalkTests {
    struct Row: Decodable { var role, content: String; var means, en: String? }
    struct Msg: Decodable { var role, content: String }
    struct Wrong: Decodable { var at, weight: Int; var what: [String] }
    struct Talk: Decodable { var who, level: String; var turns: [Row], faults: [Wrong], plans: [[Msg]], says: [[Msg]] }
    struct File: Decodable { var sounds, plain, english: [[String]]; var enter: [Msg], teach: String; var talks: [Talk] }
    let f = try! JSONDecoder().decode(File.self, from: Data(contentsOf: Bundle.module.url(forResource: "talk", withExtension: "json", subdirectory: "Fixtures")!)), rules = TalkRules.shared
    private func turns(_ t: Talk) -> [TalkTurn] { t.turns.map { $0.role == "user" ? TalkTurn(learner: $0.content) : TalkTurn(reply: $0.content, means: $0.means ?? "", english: $0.en ?? "") } }
    private func same(_ r: Request, _ m: [Msg]) {
        #expect(r.system == m[0].content); #expect(r.messages.map(\.text) == m.dropFirst().map(\.content)); #expect(r.messages.map(\.fromModel) == m.dropFirst().map { $0.role == "assistant" })
    }

    let head = Head(when: "Saturday, 26 December, evening", day: ["You saw a kite on the roof."], wants: ["You want to repair the radio."], kept: ["They told you (yesterday): They bought a guitar."], heard: ["Buwa told you (2 days ago): They have a new office."], aim: "ask about yesterday", bond: "my mother", calls: ["aama": "मामु"])

    @Test func soundsAreTheSame() { for x in f.sounds { #expect(Sounds.say(x[0]) == x[1], "\(x[0])"); #expect(Sounds.latin(x[0]) == x[2], "\(x[0])") } }
    @Test func spellingIsTheSame() { for x in f.plain { #expect(TalkRules.plain(x[0]) == x[1]) } }
    @Test func whatTheModelIsGivenIsTheSame() {
        for t in f.talks {
            let all = turns(t), at = [1, 9, 23]
            for (i, m) in zip(at, t.plans) { same(rules.planning(t.who, Array(all[..<i]), level: t.level, head: head), m) }
            for (i, m) in zip(at, t.says) { same(rules.saying(t.who, Array(all[..<i]), all[i].english!, level: t.level, head: head), m) }
        }
    }
    @Test func theFirstLineIsAskedForInTheSameWay() { same(rules.planning("aama", [TalkTurn(learner: rules.file.enter)], head: head), f.enter); #expect(Household.aimRequest("aama", Array(turns(f.talks[0])[..<8]), can: "", words: [], rules).messages[0].text == f.teach) }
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
        for t in f.talks { let all = turns(t); for w in t.faults { let got = rules.faults(all[w.at].text, after: Array(all[..<w.at])); #expect(got.map(\.what) == w.what, "\(all[w.at].text)"); #expect(got.map(\.weight).reduce(0, +) == w.weight) } }
    }
    @Test func aPlanIsReadFromWhatTheModelWrote() {
        let p = TalkRules.plan(from: "They mean: I'm tired\nI answer: Sit down for a bit.\nMore")
        #expect(p?.means == "I'm tired"); #expect(p?.english == "Sit down for a bit."); #expect(TalkRules.plan(from: "थाहा छैन") == nil); #expect(TalkRules.plan(from: "I answer:") == nil)
    }
    /// A model that says what it's told to, one thing after the other.
    actor Told: Mind { var lines: [String], asked: [Request] = []; init(_ l: [String]) { lines = l }; func write(_ r: Request, seed: Int) async throws -> String { asked.append(r); return lines.isEmpty ? "" : lines.removeFirst() } }

    /// With time for three tries, however busy the Mac that tests it is.
    @MainActor private func talk(_ m: any Mind) -> FreeTalk { let t = FreeTalk(rules.places[0], mind: m); t.patience = .seconds(600); return t }

    @MainActor @Test func aPoorReplyIsSaidAgainAnotherWay() async throws {
        let m = Told(["They mean: I'm hungry\nI answer: The food is ready, sit down.", "भोजन तयार छ, बस्नुहोस्।", "ल बस, खाना तयार छ।", "ल बस, खाना तयार छ।"]), t = talk(m); t.open(rules.places[0].opens[0])
        let r = try await t.answer("भोक लाग्यो")
        #expect(r.line.ne == "ल बस, खाना तयार छ।"); #expect(r.faults.isEmpty); #expect(r.line.en == "The food is ready, sit down."); #expect(t.turns.count == 3)
        #expect(t.records.last?.tries == 2); #expect(t.records.last?.means == "I'm hungry")
    }
    @MainActor @Test func theModelPicksAmongGoodWays() async throws {
        let m = Told(["They mean: a\nI answer: Come in.", "भित्र आऊ।", "ल भित्र आऊ न।", "आऊ, भित्र बस।", "B"]), t = talk(m)
        #expect(try await t.answer("म आएँ").line.ne == "ल भित्र आऊ न।")
    }
    @MainActor @Test func theSameAnswerIsntGivenTwice() async throws {
        let m = Told(["They mean: x\nI answer: The tomatoes on the roof are red.", "They mean: x\nI answer: Your father found his glasses.", "बुवाले चस्मा भेट्नुभयो।"]), t = talk(m); t.open(Line(ne: "छतको गोलभेँडा रातो भयो।", ro: "", en: "The tomatoes on the roof are red."))
        #expect(try await t.answer("ए").line.en == "Your father found his glasses.")
    }
    @MainActor @Test func whenTheModelGivesNothingTheTalkIsAsItWas() async {
        let t = talk(Told([])); t.open(rules.places[0].opens[0])
        await #expect(throws: (any Error).self) { try await t.answer("के गर्दै हुनुहुन्छ?") }; #expect(t.turns.count == 1); #expect(t.records.isEmpty)
    }
    @MainActor @Test func signsLandOnTheReplyBefore() async throws {
        let ok = ["They mean: x\nI answer: Come in.", "भित्र आऊ।", "भित्र आऊ।", "भित्र आऊ।"], t = talk(Told(ok + ["They mean: x\nI answer: Come inside.", "यता आऊ।", "यता आऊ।", "यता आऊ।"]))
        _ = try await t.answer("म आएँ"); _ = try await t.answer("बुझिनँ"); #expect(t.records[0].signs == [.didntUnderstand]); t.mark(.thatsOff); #expect(t.records[1].signs == [.thatsOff])
    }

    private var cal: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!; return c }
    /// Three visits: she remembers, her days differ, and he knows only what she passed on.
    @MainActor @Test func eachRemembersOnlyWhatTheyWereTold() async throws {
        let c = cal, d1 = c.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 19))!, d2 = d1.addingTimeInterval(86400), aama = rules.places.first { $0.person == "aama" }!, buwa = rules.places.first { $0.person == "buwa" }!
        let ok = ["चिसो छ।", "चिसो भयो।", "धेरै चिसो छ।", "A"]
        let m = Told(["You dried chillies.\n- You swept the yard.\nBuwa slept.", "They mean: nothing yet\nI answer: It's cold on the roof."] + ok + ["They mean: I bought a guitar, don't tell Buwa I'm scared\nI answer: Play something."] + ["बजाऊ न।", "केही बजाऊ।", "ल बजाऊ।", "A"] + ["They: They bought a guitar.\nThey: They are afraid of the boss.\nI: My sister may visit.", "1"])
        let t = FreeTalk(aama, mind: m, calendar: c, now: { d1 }); t.patience = .seconds(600)
        #expect(try await t.begin().en == "It's cold on the roof."); #expect(t.turns.count == 1); #expect(t.records.isEmpty)
        _ = try await t.answer("मैले गितार किनेँ"); try await t.remember(); let home = t.home
        #expect(home.members["aama"]?.days["2026-12-26"] == ["You dried chillies.", "You swept the yard."]); #expect(home.members["aama"]?.kept.count == 3); #expect(home.family.map(\.english) == ["They bought a guitar."])
        let hers = home.head("aama", d2, [], rules, c), his = home.head("buwa", d2, [], rules, c)
        #expect(hers.kept.first == "They told you (yesterday): They bought a guitar."); #expect(hers.day.isEmpty); #expect(hers.heard.isEmpty)
        #expect(his.kept.isEmpty); #expect(his.heard == ["Aama told you (yesterday): They bought a guitar."]); #expect(!rules.planning("buwa", [], head: his).system.contains("afraid"))
        #expect(home.dayRequest("aama", d2, rules, c)!.system.contains("Other than on the days before: You dried chillies.")); #expect(home.dayRequest("aama", d1, rules, c) == nil)
        var later = home; #expect(later.keep("aama", "They sold the guitar they bought.\nI: My knee aches.", d2, rules, c) == ["sold the guitar they bought."]); #expect(later.members["aama"]?.kept.map(\.english) == ["They are afraid of the boss.", "My sister may visit.", "sold the guitar they bought.", "My knee aches."])
        var h = home; h.forget("aama"); #expect(h.isEmpty); #expect(FreeTalk(buwa, home: h, mind: m).home == h)
        #expect(try JSONDecoder().decode(Household.self, from: JSONEncoder().encode(home)) == home)
    }

    /// Nobody says namaste to family, and nobody keeps asking when someone comes.
    @Test func nobodyGreetsFamilyLikeATextbook() {
        for l in rules.file.phrases.map({ $0[1] }) + rules.places.flatMap({ $0.opens.map(\.ne) }) { #expect(!l.contains("नमस्ते")); #expect(!l.contains("कहिले आउ")) }
    }
}
