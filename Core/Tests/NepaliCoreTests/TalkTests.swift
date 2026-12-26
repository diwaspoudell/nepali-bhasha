import Foundation
import Testing
@testable import NepaliCore

/// The app has to say, ask and throw out the same as tools/talk, where the talks were tried.
struct TalkTests {
    struct Line: Decodable { var role, content: String; var means, en: String? }
    struct Msg: Decodable { var role, content: String }
    struct Wrong: Decodable { var at, weight: Int; var what: [String] }
    struct Talk: Decodable { var who, level: String; var turns: [Line], faults: [Wrong], plans: [[Msg]], says: [[Msg]] }
    struct File: Decodable { var sounds, plain: [[String]]; var talks: [Talk] }
    let f = try! JSONDecoder().decode(File.self, from: Data(contentsOf: Bundle.module.url(forResource: "talk", withExtension: "json", subdirectory: "Fixtures")!)), rules = TalkRules.shared
    private func turns(_ t: Talk) -> [Turn] { t.turns.map { $0.role == "user" ? Turn(learner: $0.content) : Turn(reply: $0.content, means: $0.means ?? "", english: $0.en ?? "") } }
    private func same(_ r: Request, _ m: [Msg]) {
        #expect(r.system == m[0].content); #expect(r.messages.map(\.text) == m.dropFirst().map(\.content)); #expect(r.messages.map(\.fromModel) == m.dropFirst().map { $0.role == "assistant" })
    }

    @Test func soundsAreTheSame() { for x in f.sounds { #expect(Sounds.say(x[0]) == x[1], "\(x[0])"); #expect(Sounds.latin(x[0]) == x[2], "\(x[0])") } }
    @Test func spellingIsTheSame() { for x in f.plain { #expect(TalkRules.plain(x[0]) == x[1]) } }
    @Test func whatTheModelIsGivenIsTheSame() {
        for t in f.talks {
            let all = turns(t), at = [1, 9, 23]
            for (i, m) in zip(at, t.plans) { same(rules.planning(t.who, Array(all[..<i]), level: t.level), m) }
            for (i, m) in zip(at, t.says) { same(rules.saying(t.who, Array(all[..<i]), all[i].english!, level: t.level), m) }
        }
    }
    @Test func theSameRepliesAreThrownOut() {
        for t in f.talks { let all = turns(t); for w in t.faults { let got = rules.faults(all[w.at].text, after: Array(all[..<w.at])); #expect(got.map(\.what) == w.what, "\(all[w.at].text)"); #expect(got.map(\.weight).reduce(0, +) == w.weight) } }
    }
    @Test func aPlanIsReadFromWhatTheModelWrote() {
        let p = TalkRules.plan(from: "They mean: I'm tired\nI answer: Sit down for a bit.\nMore")
        #expect(p?.means == "I'm tired"); #expect(p?.english == "Sit down for a bit."); #expect(TalkRules.plan(from: "थाहा छैन") == nil); #expect(TalkRules.plan(from: "I answer:") == nil)
    }
    /// Nobody says namaste to family, and nobody keeps asking when someone comes.
    @Test func nobodyGreetsFamilyLikeATextbook() {
        for p in rules.file.phrases { #expect(!p[1].contains("नमस्ते")); #expect(!p[1].contains("कहिले आउ")) }
    }
}
