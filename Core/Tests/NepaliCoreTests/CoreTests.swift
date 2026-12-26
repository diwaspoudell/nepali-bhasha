import Foundation
import Testing
@testable import NepaliCore

func fixture(_ name: String) throws -> Data { try Data(contentsOf: Bundle.module.url(forResource: "Fixtures/" + name, withExtension: nil)!) }

@Suite struct ContentTests {
    let c = Content.shared
    @Test func everyLineIsWholeAndHasAVoice() {
        #expect(Set(c.items.map(\.id)).count == c.items.count)
        for i in c.items {
            #expect(!i.ne.isEmpty && !i.ro.isEmpty && !i.en.isEmpty && !i.ask.isEmpty)
            for n in i.need { #expect(c.items.firstIndex { $0.id == n }! < c.items.firstIndex { $0.id == i.id }!, "\(i.id) needs \(n), which comes later") }
            if i.isListening { continue }
            #expect(c.can[i.family] != nil, "\(i.id)")
            #expect(Voices.shared.clip(i.ne) != nil, "no voice for \(i.ne)")
            #expect((Voices.shared.shapes[i.ne]?.count ?? 0) >= 5, "nothing to compare \(i.ne) with")
            if i.level == .word { #expect(i.sounds!.map { $0[0] }.joined() == Item.split(i.ne).joined(), "\(i.id) isn't built from its sounds") }
            else { #expect(i.pieces!.flatMap { Item.split($0[0]) } == Item.split(i.ne), "\(i.id) isn't made of its pieces") }
        }
    }
    @Test func faresAreSpelledAndSpoken() {
        #expect(c.fare(900).ne == "नौ सय।"); #expect(c.fare(850).ro == "āṭh say pachās."); #expect(1000.nepali == "१०००")
        for n in stride(from: 400, through: 1000, by: 50) { #expect(Voices.shared.clip(c.fare(n).ne, .driver) != nil, "\(n)") }
        for (k, l) in c.lines { #expect(Voices.shared.clip(l.ne) != nil, "\(k)") }
    }
}

@Suite struct SightTests {
    @Test func namesOnlyWhatItIsSureOf() {
        #expect(Sight.named([("table", 0.4), ("cup", 0.8), ("tableware", 0.9)])?.en == "cup")
        #expect(Sight.named([("cup", 0.2)]) == nil); #expect(Sight.named([("spaceship", 0.9)]) == nil)
        let labels = Sight.all.flatMap(\.sees); #expect(Set(labels).count == labels.count, "one label, two words")
        for s in Sight.all { #expect(Voices.shared.clip(s.ne) != nil, "\(s.en)") }
    }
}

/// Twelve invented learners over fourteen evenings, first played by the mockup's own code.
@Suite struct RuleTests {
    struct File: Decodable {
        struct Expect: Decodable { var s: String?, due: Due?, pace: Int?, leap: Int?, pick: [String]?, may: String?, plan: String?, owned: [Int]?, open: Int?, next: Int? }
        enum Due: Decodable { case days(Int), items([String])
            init(from d: Decoder) throws { let c = try d.singleValueContainer(); if let n = try? c.decode(Int.self) { self = .days(n) } else { self = .items(try c.decode([String].self)) } } }
        struct Step: Decodable { var op: String, id: String?, g: Int?, n: Int?, k: String?, good: Bool?, expect: Expect? }
        var ids: [String], families: [String], traces: [[Step]]
    }

    @Test func givesTheSameAnswersAsTheMockup() throws {
        let f = try JSONDecoder().decode(File.self, from: fixture("rules.json")), c = Content.shared
        #expect(f.ids == c.items.map(\.id))
        var steps = 0
        for (t, trace) in f.traces.enumerated() {
            var me = Learner(), today = 20000, tonight: Tonight? = nil
            for (i, s) in trace.enumerated() {
                let at: Comment = "learner \(t), step \(i): \(s.op) \(s.id ?? "") \(s.g ?? -1)", e = s.expect; steps += 1
                switch s.op {
                case "guess": me.begin(at: s.n!, today: today)
                case "evening": try #require(me.plan().scene == e!.plan!, at); tonight = Tonight(e!.plan!)
                case "answer":
                    me.answer(c[s.id!]!, Answer(rawValue: s.g!)!, today: today, tonight: &tonight!)
                    try #require(f.ids.map { String(me.strength($0)) }.joined() == e!.s!, at)
                    if case .days(let n) = e!.due! { try #require(me.memory[s.id!]!.due - today == n, at) }
                    try #require(me.pace.rawValue == e!.pace!, at); try #require(me.newSentences == e!.leap!, at)
                    try #require(c.items.map { me.mayMeet($0, tonight: tonight) ? "1" : "0" }.joined() == e!.may!, at)
                    try #require(f.families.map { me.pick($0, tonight: tonight)?.id ?? "" } == e!.pick!, at)
                case "end":
                    me.finish(s.k!, good: s.good!, tonight: tonight!, today: today); tonight = nil
                    try #require(Item.Level.allCases.map { me.owned($0) } == e!.owned!, at); try #require(me.open() == e!.open!, at)
                    try #require(me.nextDue(after: today) - today == e!.next!, at)
                default:
                    today += s.n!
                    if case .items(let l) = e!.due! { try #require(me.due(today: today).map(\.id) == l, at) }
                }
                if i % 25 == 0 { me = try JSONDecoder().decode(Learner.self, from: JSONEncoder().encode(me)) } // closing and opening the app changes nothing
            }
        }
        #expect(steps > 1500)
    }

    @Test func anUpdateKeepsEverythingAndAddsAfterIt() throws {
        var me = Learner(), night = Tonight("taxi"); let c = Content.shared
        for id in ["kati", "mahango", "dai"] { me.answer(c[id]!, .easy, today: 100, tonight: &night); me.answer(c[id]!, .easy, today: 100, tonight: &night) }
        me.finish("taxi", good: true, tonight: night, today: 100)
        var bigger = c
        bigger.items.insert(Item(id: "bista", scene: "taxi", family: "slow", level: .word, ne: "बिस्तारै", ro: "bistārai", en: "slowly", ask: "Ask them to slow down", need: ["kati"]), at: 0)
        #expect(["kati", "mahango", "dai"].allSatisfy { me.strength($0) == 2 })
        #expect(me.pick("slow", tonight: Tonight("taxi"), in: bigger)?.id == "bista")
        #expect(me.owned(.word, in: bigger) == me.owned(.word))
        let old = #"{"memory":{"kati":{"strength":4,"misses":0,"times":5,"due":120,"from":3,"guessed":false}},"gone":true}"#
        #expect(try JSONDecoder().decode(Learner.self, from: Data(old.utf8)).strength("kati") == 4)
    }

    @Test func twoPhonesKeepTheBestOfBoth() {
        var a = Learner(), night = Tonight("taxi"); let c = Content.shared
        a.answer(c["kati"]!, .easy, today: 10, tonight: &night); var b = a
        a.answer(c["kati"]!, .easy, today: 11, tonight: &night); a.finish("taxi", good: true, tonight: night, today: 11)
        b.answer(c["aama"]!, .easy, today: 12, tonight: &night); b.finish("dinner", good: true, tonight: night, today: 12)
        for m in [a.merged(with: b), b.merged(with: a)] { #expect(m.strength("kati") == a.strength("kati")); #expect(m.strength("aama") == 1); #expect(Set(m.played) == ["taxi", "dinner"]) }
    }
}

@Suite struct EarTests {
    struct File: Decodable {
        enum Cell: Decodable { case line(String), number(Double)
            init(from d: Decoder) throws { let c = try d.singleValueContainer(); if let n = try? c.decode(Double.self) { self = .number(n) } else { self = .line(try c.decode(String.self)) } } }
        struct Case: Decodable { var file: String, line: String, count: Int, first: [Double], middle: [Double], rank: [[Cell]] }
        var lines: [String], cases: [Case]
    }
    func sound(_ name: String) throws -> [Float] { try fixture(name).withUnsafeBytes { b in (0..<b.count / 2).map { Float(Int16(littleEndian: b.loadUnaligned(fromByteOffset: $0 * 2, as: Int16.self))) / 32768 } } }

    @Test func hearsWhatTheMockupHears() throws {
        let f = try JSONDecoder().decode(File.self, from: fixture("speech.json")), voices = Voices.shared.shapes.filter { f.lines.contains($0.key) }
        for c in f.cases {
            let g = try #require(Ear.shape(of: sound(c.file)))
            #expect(g.count == c.count)
            #expect(zip(g[0], c.first).allSatisfy { abs($0 - $1) < 0.01 }); #expect(zip(g[g.count / 2], c.middle).allSatisfy { abs($0 - $1) < 0.01 })
            for (m, r) in zip(Ear.rank(g, against: voices), c.rank) { if case .line(let l) = r[0], case .number(let d) = r[1] { #expect(m.line == l); #expect(abs(m.distance - d) < 0.01) } }
        }
    }
    @Test func acceptsTheLineAndTurnsDownOthers() throws {
        let f = try JSONDecoder().decode(File.self, from: fixture("speech.json")), v = Voices.shared.shapes
        for c in f.cases {
            let g = try Ear.shape(of: sound(c.file))
            #expect(Ear.judge(g, wanted: c.line, against: v) == .right)
            for o in f.cases where o.line != c.line { #expect(Ear.judge(g, wanted: o.line, against: v) != .right, "\(c.line) taken for \(o.line)") }
        }
        #expect(Ear.shape(of: [Float](repeating: 0, count: 16000)) == nil)
        #expect(Ear.judge(nil, wanted: "कति?", against: v) == .nothing)
    }
    @Test func shapesSurvivePacking() throws {
        let g = try #require(Ear.shape(of: sound("heard-0.pcm"))), back = Ear.open(Ear.pack(g))
        #expect(back.count == g.count && zip(g.joined(), back.joined()).allSatisfy { abs($0 - $1) < 0.02 })
    }
    /// A short word, then silence: it stops soon after. Silence alone, or a steady noise: it gives up, and knows that nobody spoke. Talk without end: it stops at fifteen seconds.
    @Test func knowsWhenYouHaveFinished() {
        func stop(_ level: (Double) -> Double) -> (at: Double, voice: Bool) { var e = Endpoint(), t = 0.0; while t < 20 { t += 0.05; if e.add(level(t), seconds: 0.05) { break } }; return (t, e.hasVoice) }
        func talk(_ t: Double) -> Double { t.truncatingRemainder(dividingBy: 0.3) < 0.1 ? 0.06 : 0.2 }
        for loud in [1, 0.1, 0.02] { // the same word near the phone, held away, and nearly whispered
            let word = stop { $0 > 0.5 && $0 < 1.1 ? 0.2 * loud : 0.0003 }; #expect(word.voice && word.at > 2.2 && word.at < 2.7, "\(loud)")
            let pause = stop { ($0 > 0.5 && $0 < 1.5 || $0 > 2.4 && $0 < 3.4) ? talk($0) * loud : 0.0003 }; #expect(pause.at > 4.5 && pause.at < 5, "a pause for breath at \(loud) isn't the end: \(pause.at)")
        }
        let atOnce = stop { $0 < 1.4 ? talk($0) : 0.003 }; #expect(atOnce.voice && atOnce.at > 2.5 && atOnce.at < 3, "cut off someone who started at once: \(atOnce.at)")
        for still in [0.0002, 0.003, 0.2] { let s = stop { _ in still }; #expect(!s.voice && abs(s.at - 6) < 0.2) }
        #expect(abs(stop { $0.truncatingRemainder(dividingBy: 2) < 1.2 ? talk($0) : 0.003 }.at - 20) < 0.2)
        let late = stop { $0 > 5.8 && $0 < 7.5 ? talk($0) : 0.0003 }; #expect(late.voice && late.at > 8.5, "someone who begins late is stopped: \(late.at)")
    }
}

@Suite struct TermTests {
    let c = Content.shared, v = Voices.shared
    func learner(_ words: [String: String]) -> Learner { var me = Learner(); for (k, w) in words { me.setTerm(k, w) }; return me }

    @Test func nothingIsAssumedAndTheChosenWordIsUsed() {
        #expect(Learner().terms.isEmpty && Learner().address(.mother) == nil)
        let me = learner(["mother": "mami", "father": "baabuji", "driver": "bhai"])
        #expect(me.mine("मिठो छ आमा।") == "मिठो छ ममी।" && me.mine("नमस्ते बुबा।") == "नमस्ते बाबुजी।" && me.mine("महँगो भयो दाइ।") == "महँगो भयो भाइ।")
        #expect(me.mine("namaste āmā.") == "namaste mamī.")
        #expect(me.said(c["dai"]!).en == "younger brother")
        #expect(learner(["driver": "ankal"]).mine("that's expensive, brother") == "that's expensive, uncle")
    }
    @Test func typedWordsAndNoWord() {
        let own = learner(["mother": "Sunita", "driver": "-"])
        #expect(own.mine("नमस्ते आमा।") == "नमस्ते Sunita." && own.mine("it's delicious, mother") == "it's delicious, Sunita" && own.mine("Call her “mother”") == "Call her “Sunita”")
        #expect(own.mine("महँगो भयो दाइ।") == "महँगो भयो।" && own.mine("that's expensive, brother") == "that's expensive")
        #expect(own.address(.mother)?.sounds.map { $0[0] } == ["Su", "ni", "ta"])
        #expect(learner(["mother": "राजु बुवा"]).address(.mother)?.sounds.map { $0[0] } == ["रा", "जु", "बु", "वा"])
        #expect(learner(["mother": "श्रीमती"]).address(.mother)?.sounds.map { $0[0] } == ["श्री", "म", "ती"])
    }
    @Test func usualSpellingsFindTheRecordedWord() {
        let q = c.asking(.mother), f = c.asking(.father)
        #expect(q.value(typed: " Mummy ") == "mami" && q.value(typed: "aama") == "aama" && q.value(typed: "माइ") == "maai" && q.value(typed: "Sanu  Maa") == "Sanu Maa")
        #expect(f.value(typed: "Daddy") == "daddy" && f.value(typed: "buwa") == "buba")
    }
    /// Every word on offer has a recording in every line it can appear in, and something to compare speech with.
    @Test func everyWordOnOfferHasItsVoices() {
        for p in Person.allCases { for o in c.asking(p).options {
            let me = learner([p.rawValue: o.id])
            for i in c.items where !i.isListening {
                #expect(me.aloud(me.mine(i.ne)) != nil, "\(me.mine(i.ne))")
                #expect(me.heard(as: i.ne).count == (v.shapes[i.ne] == nil ? 0 : 1), "\(me.mine(i.ne))")
                for w in i.pieces ?? [] { #expect(me.aloud(me.mine(w[0])) != nil, "\(me.mine(w[0]))") }
            }
            for l in ["नमस्ते आमा।", "नमस्ते बुबा।"] { #expect(me.aloud(me.mine(l)) == me.mine(l) && me.heard(as: l) == [me.mine(l)]) }
        } }
    }
    /// The voice never says another family's word: it leaves a typed one out, or stays silent.
    @Test func neverPlaysTheWrongWord() {
        let me = learner(["mother": "Sunita", "father": "राजु बुवा", "driver": "Ramesh"])
        #expect(me.aloud("मिठो छ Sunita।") == "मिठो छ।" && me.aloud("नमस्ते राजु बुवा।") == "नमस्ते।" && me.aloud("Sunita") == nil)
        for i in c.items where !i.isListening {
            guard let l = me.aloud(me.mine(i.ne)) else { continue }
            for p in Person.allCases { #expect(!l.contains(c.asking(p).usual.ne), "\(l)") }
        }
        #expect(me.heard(as: "मिठो छ आमा।").count == c.asking(.mother).options.count + 1)
    }
    /// For every lesson there is and every later one. A relative's word may stand in an item only as a word that gets asked,
    /// so a new "aunt" or "brother-in-law" needs a question in TERMS first. Anywhere else there can't be one at all.
    @Test func noLessonHasAFixedWordForSomeone() throws {
        let asked = Set(c.terms.filter { $0.item != nil }.map(\.usual.ne)), me = learner(["mother": "Xx", "father": "Yy", "driver": "Zz", "host": "friend"])
        for i in c.items {
            let texts = [i.ne] + (i.pieces ?? []).map { $0[0] }
            for t in texts {
                #expect(Kin.nepali(in: t).isSubset(of: asked), "\(i.id): \(t) has a word nobody asked about")
                #expect(Kin.nepali(in: me.mine(t)).isEmpty, "\(i.id): \(me.mine(t)) still has it")
            }
            if !asked.contains(i.ne) { for t in [i.ask, i.en] { #expect(Kin.english(in: me.mine(t)).isEmpty, "\(i.id): \(me.mine(t))") } }
        }
        var rest = c.lines.values.map(\.ne) + c.seat.flatMap { [$0.asked.ne, $0.answer.ne, $0.other.ne] } + c.film + c.phrasebook.map(\.ne) + c.covers.map(\.word)
        rest += c.things.flatMap { [$0.ne, $0.sentence.ne] } + Sight.all.map(\.ne) + c.buys.map(\.ne)
        for t in rest { #expect(Kin.nepali(in: t).isEmpty, "\(t)") }
        for t in c.phrasebook.map(\.en) + c.seat.flatMap({ [$0.asked.en, $0.answer.en] }) + c.covers.flatMap({ [$0.title, $0.line] }) + Array(c.want.values) { #expect(Kin.english(in: t).subtracting(["mother"]).isEmpty, "\(t)") }
    }
    /// The app's own texts too: no relative's word in Nepali, and "partner" only where it can turn into "friend".
    @Test func noScreenHasAFixedWordForSomeone() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        var files = 0
        for folder in ["App", "Widget", "Shared", "Core/Sources"] {
            let all = FileManager.default.enumerator(at: root.appending(path: folder), includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? []
            for f in all where f.pathExtension == "swift" {
                files += 1
                for (n, l) in try String(contentsOf: f, encoding: .utf8).split(separator: "\n", omittingEmptySubsequences: false).enumerated() where !l.contains("///") {
                    if !folder.hasPrefix("Core"), !f.lastPathComponent.hasPrefix("Autopilot") { #expect(Kin.nepali(in: String(l)).isEmpty, "\(f.lastPathComponent):\(n + 1)") }
                    if l.replacingOccurrences(of: "\"partner\"", with: "").contains("partner") { #expect(l.contains("family("), "\(f.lastPathComponent):\(n + 1) says partner to everyone") }
                }
            }
        }
        #expect(files > 20)
    }
    @Test func aFriendsFamilyIsNotAPartners() {
        #expect(learner(["host": "friend"]).family("What does your partner call their mother?") == "What does your friend call their mother?")
        #expect(learner(["host": "partner"]).family("your partner") == "your partner")
    }
    /// Learning for your own parents: no partner in the questions, no guest in the evening, and every replacement still finds its text.
    @Test func yourOwnFamilyIsNobodyElses() throws {
        let c = Content.shared, me = learner(["host": "own"]), root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        #expect(c.host.options.map(\.id) == ["partner", "friend", "own"])
        #expect(me.family(c.asking(.mother).ask) == "What do you call your mother?")
        #expect(me.family(c.asking(.father).ask) == "And your father?")
        let code = try ["Dinner", "Scene", "Terms"].map { try String(contentsOf: root.appending(path: "Sources/NepaliCore/\($0).swift"), encoding: .utf8) }.joined()
        let texts = code + c.terms.flatMap { [$0.ask, $0.hint, $0.again ?? ""] }.joined(separator: "\n") + c.items.compactMap(\.note).joined(separator: "\n")
        for pair in c.own { #expect(pair.count == 2 && texts.contains(pair[0]), "nothing says “\(pair[0])” any more") }
        for t in c.terms.flatMap({ [$0.ask, $0.hint] }) + c.items.compactMap(\.note) {
            let x = me.family(t).lowercased().replacingOccurrences(of: "friendly", with: "")
            #expect(!["partner", "friend", " their ", "the family", "they use"].contains { x.contains($0) }, "\(x)")
        }
        let s = c.score["own"]!, guest = ["guest", "family", "तपाईं", "distance"]
        for t in [s.low, s.high, s.what, s.close, s.far, s.closeEnd, s.farEnd, s.tip] { #expect(!guest.contains { t.contains($0) }, "\(t)") }
        for (k, l) in c.lines where k.hasPrefix("own.") { #expect(c.lines[String(k.dropFirst(4))] != nil && !["हुनुहुन्छ", "नुभयो", "नुस्"].contains { l.ne.contains($0) }, "\(k) speaks to a guest") }
    }
    /// Changing whose dinner it is asks for that family's words again.
    @Test func anotherFamilyIsAskedAgain() {
        var me = learner(["host": "partner", "mother": "mami", "father": "buba", "driver": "dai"])
        me.change("partner", for: "host"); #expect(me.terms["mother"] == "mami")
        me.change("own", for: "host"); #expect(me.terms == ["host": "own", "driver": "dai"])
    }
    @Test func aWordInLatinLettersEndsInAFullStop() {
        let me = learner(["mother": "Sanu Maa"])
        #expect(me.mine("नमस्ते आमा।") == "नमस्ते Sanu Maa." && me.aloud("नमस्ते Sanu Maa.") == "नमस्ते।")
        #expect(learner(["mother": "सानु माँ"]).mine("नमस्ते आमा।") == "नमस्ते सानु माँ।")
    }
    @Test func wordsSurviveASaveAndAnOldSave() throws {
        let me = learner(["mother": "mami", "father": "?"])
        let back = try JSONDecoder().decode(Learner.self, from: JSONEncoder().encode(me))
        #expect(back.terms == me.terms && back.address(.father)?.isUnsure == true)
        #expect(try JSONDecoder().decode(Learner.self, from: Data("{}".utf8)).terms.isEmpty)
    }
}

/// Words for relatives and other forms of address, to catch one that a lesson takes for granted.
enum Kin {
    static let words: Set<String> = Set("आमा बुबा बुवा बा बाबा बाबु बाबुजी ममी मुमा माँ माई ड्याडी दाइ दाजु भाइ दिदी बहिनी काका काकी मामा माइजू फुपू फुपाजु ठूलोबुबा ठूलीआमा सानिमा सानोबुबा अङ्कल अंकल आन्टी छोरा छोरी श्रीमान श्रीमती लोग्ने स्वास्नी ससुरा सासु सम्धी सम्धिनी भाउजू देवर नन्द जेठान ज्वाइँ बुहारी भतिजा भतिजी भान्जा भान्जी नाति नातिनी हजुरआमा हजुरबुबा सर मिस म्याडम".split(separator: " ").map(String.init))
    static let glosses: Set<String> = ["mother", "father", "mom", "mum", "dad", "brother", "sister", "uncle", "aunt", "auntie", "son", "daughter", "husband", "wife", "partner", "sir", "madam", "grandmother", "grandfather", "cousin"]
    static func nepali(in t: String) -> Set<String> {
        words.intersection(t.unicodeScalars.split { !((0x0900...0x0963).contains($0.value) || (0x0970...0x097F).contains($0.value)) }.map { String(Substring($0)) })
    }
    static func english(in t: String) -> Set<String> { glosses.intersection(t.lowercased().split { !$0.isLetter }.map(String.init)) }
}
