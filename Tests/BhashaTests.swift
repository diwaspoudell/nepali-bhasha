import FoundationModels
import UIKit
import Vision
import XCTest
@testable import NepaliBhasha

@MainActor
final class BhashaTests: XCTestCase {
    let course = Course.shared

    // MARK: content
    func testEveryLineHasBothScripts() {
        let deva = CharacterSet(charactersIn: "\u{0900}"..."\u{097F}")
        XCTAssertGreaterThan(course.allLines.count, 100)
        for l in course.allLines {
            XCTAssertNotNil(l.ne.rangeOfCharacter(from: deva), l.ne)
            XCTAssertNil(l.ro.rangeOfCharacter(from: deva), l.ro)
        }
        for t in course.talk.turns { XCTAssertTrue(t.replies.contains { $0.fit == 2 }, t.line.en); XCTAssertEqual(Set(t.replies.map(\.ne)).count, t.replies.count) }
        for q in course.check { XCTAssertEqual(Set(q.answers).count, q.answers.count, q.id) }
        XCTAssertEqual(Set(course.phrases.map(\.id)).count, course.phrases.count)
        XCTAssertEqual(Set(course.things.map(\.id)).count, course.things.count)
        for p in course.dial.people.map(\.id) + course.people.map(\.id) { for m in ["ok", "glad", "hmm"] { XCTAssertNotNil(UIImage(named: "\(p)-\(m)"), "\(p)-\(m)") } }
        XCTAssertNotNil(UIFont(name: "AnekDevanagari-Regular", size: 12) ?? UIFont.fontNames(forFamilyName: "Anek Devanagari").first.flatMap { UIFont(name: $0, size: 12) })
    }
    func testThingsUseLabelsVisionKnows() throws {
        let known = Set(try VNClassifyImageRequest().supportedIdentifiers())
        for t in course.things { XCTAssertFalse(known.isDisjoint(with: t.sees), "\(t.id) has no label Vision can return") }
    }

    // MARK: level check
    private func run(_ right: (Course.Question) -> Bool) -> LevelCheck {
        var c = LevelCheck(bank: course.check); while let q = c.next() { c.answer(q, right: right(q)) }; return c
    }
    func testCheckAdapts() {
        let none = run { _ in false }, all = run { _ in true }
        XCTAssertEqual(none.asked.count, 6); XCTAssertEqual(Set(all.asked.map(\.id)).count, 6)
        XCTAssertTrue(none.scores.values.allSatisfy { $0 < 24 }); XCTAssertTrue(all.scores.values.allSatisfy { $0 >= 60 })
        XCTAssertGreaterThan(all.asked.map(\.level).reduce(0, +), none.asked.map(\.level).reduce(0, +))
        for c in [none, all] { XCTAssertEqual(Set(c.asked.map(\.skill)).count, 4) }
    }
    func testLessonSkipsWhatYouKnow() {
        let f = URL.temporaryDirectory.appending(path: UUID().uuidString + ".json"), app = AppModel(file: f)
        XCTAssertEqual(app.rounds, Round.allCases)
        app.finishCheck(run { _ in true }); XCTAssertEqual(app.rounds, [.isWords, .dial, .say])
        app.progress.started = true
        XCTAssertEqual(app.finishTalk(good: 4, missed: ["चिनी नहाल्नुस्।"]), 180); XCTAssertEqual(app.progress.metres, 1580); XCTAssertEqual(app.progress.stop, 1)
        let again = AppModel(file: f); XCTAssertEqual(again.progress.metres, 1580); XCTAssertEqual(again.phase, .home); XCTAssertEqual(again.progress.missed, ["चिनी नहाल्नुस्।"])
    }

    // MARK: letters
    func testLetterJudge() {
        for t in course.trace {
            let n = 44, fine = (0..<n).flatMap { y in (0..<n).map { CGPoint(x: (CGFloat($0) + 0.5) / CGFloat(n), y: (CGFloat(y) + 0.5) / CGFloat(n)) } }
            // the letter's own points, found by asking which dots land wholly on it
            let on = fine.filter { LetterJudge.covered(t.ne, strokes: [[$0]]).outside < 0.45 }
            XCTAssertTrue(LetterJudge.isGood(t.ne, strokes: on.map { [$0] }), "\(t.ne) \(LetterJudge.covered(t.ne, strokes: on.map { [$0] }))")
            XCTAssertFalse(LetterJudge.isGood(t.ne, strokes: [[CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.9, y: 0.9)]]), t.ne)
            XCTAssertFalse(LetterJudge.isGood(t.ne, strokes: stride(from: 0.02, to: 1, by: 0.06).map { [CGPoint(x: 0, y: $0), CGPoint(x: 1, y: $0)] }), "\(t.ne) scribble")
        }
    }

    // MARK: hands
    private func hand(_ up: Int, x: CGFloat = 0.5) -> HandReader.Joints {
        var h: HandReader.Joints = [.wrist: CGPoint(x: x, y: 0.2), .littleMCP: CGPoint(x: x + 0.09, y: 0.42), .middleTip: .zero]
        let f: [(VNHumanHandPoseObservation.JointName, VNHumanHandPoseObservation.JointName, CGFloat)] = [(.indexTip, .indexPIP, -0.06), (.middleTip, .middlePIP, 0), (.ringTip, .ringPIP, 0.05), (.littleTip, .littlePIP, 0.09)]
        for (i, j) in f.enumerated() { h[j.1] = CGPoint(x: x + j.2, y: 0.56); h[j.0] = CGPoint(x: x + j.2, y: i < min(up, 4) ? 0.72 : 0.44) }
        h[.thumbIP] = CGPoint(x: x - 0.12, y: 0.38); h[.thumbTip] = up == 5 ? CGPoint(x: x - 0.2, y: 0.42) : CGPoint(x: x - 0.02, y: 0.4)
        return h
    }
    func testHands() {
        for n in 1...5 { XCTAssertEqual(HandReader.read([hand(n)]).fingers, n) }
        XCTAssertTrue(HandReader.read([hand(4, x: 0.47), hand(4, x: 0.53)]).namaste)
        XCTAssertFalse(HandReader.read([hand(4, x: 0.2), hand(4, x: 0.8)]).namaste)
        XCTAssertNil(HandReader.read([]).fingers)
    }

    // MARK: camera labels, sound, clips
    func testSpotterPicksFromTheList() {
        let s = ThingSpotter(things: course.things)
        XCTAssertEqual(s.match([("structure", 0.9), ("cup", 0.5), ("table", 0.3)])?.thing.id, "cup")
        XCTAssertNil(s.match([("structure", 0.9), ("cup", 0.05)]))
    }
    func testSoundShapes() {
        func pulses(_ n: Int, _ len: Int) -> SoundShape { SoundShape(levels: Array(repeating: 0, count: 10) + (0..<n).flatMap { _ in Array(repeating: Float(0.5), count: len) + Array(repeating: Float(0.01), count: len) } + Array(repeating: 0, count: 10), step: SoundShape.step) }
        XCTAssertEqual(pulses(6, 8).beats, 6)
        XCTAssertTrue(SoundShape.compare(you: pulses(6, 9), voice: pulses(6, 8)).close)
        XCTAssertFalse(SoundShape.compare(you: pulses(6, 16), voice: pulses(6, 8)).close)
        XCTAssertFalse(SoundShape.compare(you: SoundShape(levels: Array(repeating: 0, count: 50), step: SoundShape.step), voice: pulses(6, 8)).close)
    }
    func testDiaryNames() {
        XCTAssertEqual(Diary.parse(Diary.newFile(stop: 3, now: Date(timeIntervalSince1970: 1000)))?.stop, 3); XCTAssertNil(Diary.parse(URL(filePath: "/x/notes.txt")))
    }

    // MARK: English help
    static let asks = [("I'm really thirsty", "thirsty"), ("She's talking too fast", "slower"), ("Where's the bathroom?", "toilet"), ("What do I owe you?", "how-much"), ("less sugar please", "less-sugar"), ("could you say that again", "repeat"), ("I'm freezing", "cold"), ("this tastes great", "delicious"), ("I can't understand", "dont-understand"), ("two cups of tea", "two-teas")]
    func testWordMatch() {
        var right = 0
        for (q, id) in Self.asks { let got = EnglishHelper.closest(q, course.phrases.map { ($0.id, [$0.en] + $0.also.components(separatedBy: ", ")) }); print("MATCH", q, "->", got ?? "nil", "want", id); if got == id { right += 1 } }
        XCTAssertGreaterThanOrEqual(right, 7)
        XCTAssertNil(EnglishHelper.closest("quarterly tax returns", course.phrases.map { ($0.id, [$0.en] + $0.also.components(separatedBy: ", ")) }))
    }
    func testAppleIntelligencePicks() async throws {
        try XCTSkipUnless(EnglishHelper.hasAppleIntelligence, "Apple Intelligence isn't on this Mac")
        let h = EnglishHelper(course: course); var right = 0, ai = 0
        for (q, id) in Self.asks { let f = await h.phrase(for: q); if f?.source == .appleIntelligence { ai += 1 }; print("AI", q, "->", f?.phrase.id ?? "nil", f.map { "\($0.source)" } ?? "", "want", id); if f?.phrase.id == id { right += 1 } }
        print("AI TOTAL right \(right) of \(Self.asks.count), by Apple Intelligence \(ai)")
        XCTAssertGreaterThanOrEqual(right, 7)
    }
}
