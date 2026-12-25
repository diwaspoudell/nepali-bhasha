import Foundation

/// Dinner with a partner's or a friend's family, or the learner's own. One word won't stop the rice. A phrase might, and a sentence does it warmly.
@MainActor public final class Dinner: SceneRun {
    enum Beat { case greet, well, rice, food, paid, tasty }
    public private(set) var warmth = 0, helpings = 1, look = "", isOver = false, isFamily = false
    private var most = 0, offers = 0, asked = false

    public init(learner: Learner, today: Int, stage: Stage, content: Content = .shared, random: @escaping () -> Double = { .random(in: 0..<1) }) {
        super.init("dinner", learner: learner, today: today, stage: stage, content: content, random: random)
    }
    /// The two ends of the evening's scale, and its words. Nothing to show before it's clear whose dinner this is.
    public var score: Score { learner.score(in: content) }
    /// 0 at the low end, 1 when she's about to change over.
    public var closeness: Double { max(0, min(1, Double(warmth) / max(6, Double(most) * 0.65))) }

    public func play() async throws { try await eat(); try await walkHome() }

    private func warm(_ n: Int, _ text: String) { warmth += n; look = text; stage.changed() }

    public func eat() async throws {
        for q in [content.host, content.asking(.mother), content.asking(.father)] { try await ask(q) }
        try await stage.tap("Knock", hint: learner.family("Your partner's mother has been cooking since four."))
        look = score.what
        let paid = learner.evenings.last { $0.scene == "taxi" && $0.fare > 0 }?.fare, slow = learner.pace == .slow
        let plan: [Beat] = [.greet, .well, .rice, .food] + (paid != nil && !slow ? [.paid] : []) + [.rice] + (slow ? [] : [.tasty]) + [.rice]
        stage.pose(.rest); stage.changed()
        for beat in plan {
            var instead = false
            switch beat {
            case .greet:
                try await says(hers("hello")); stage.pose(.ask)
                let i = pick("greet") ?? content["aama"]!, short = i.id == "aama"
                let r = try await line(i, hint: short && strength("aama") == 0 ? greeting : "", cue: short ? "Greet her as “mother”" : nil, as: short ? Line(ne: "नमस्ते आमा।", ro: "namaste āmā.", en: "hello, mother") : nil, lead: short ? "नमस्ते" : nil)
                most += 2; stage.pose(.glad); asked = (r.level ?? .word) > .word; instead = r.instead != nil
                warm(asked ? 3 : 2, asked ? "You asked after her. She likes that." : "She smiles and waves you in.")
            case .well:
                let learn = asked ? pick("learn") : nil
                guard let i = learn ?? pick("well") else { continue }
                try await says(hers(learn != nil ? "where" : "well")); stage.pose(.ask)
                let r = try await line(i, hint: strength(i.id) == 0 && learn == nil ? "She's asking after you." : ""), long = (r.level ?? .word) > .word
                most += 2; stage.pose(.glad); instead = r.instead != nil
                warm(long ? 2 : 1, learn != nil ? "Modest. She nods across the table." : long ? "She nods across the table." : "She hears you.")
            case .food, .tasty:
                guard let i = pick("food") else { continue }
                try await says(l(beat == .food ? "food" : "tasty")); stage.pose(.ask)
                let r = try await line(i, hint: strength(i.id) == 0 ? "She's watching you eat. Say the word she's waiting for." : ""), long = (r.level ?? .word) > .word
                most += 2; stage.pose(.glad); instead = r.instead != nil
                warm(long ? 2 : 1, long ? "That was the right thing to say." : "She looks pleased.")
            case .paid:
                let fare = paid!, x = content.offer(fare, politely: false)
                try await says(hers("paid")); stage.pose(.ask)
                let r = try await stage.make(Prompt(line: x, cue: "Tell her: \(fare)", hint: hint(""), tiles: Item.words(x.ne, x.ro)))
                said.append((nil, x.ne, r.answer)); most += 1
                warm(1, fare > 600 ? "She thinks he robbed you." : "She approves."); stage.pose(fare > 600 ? .lean : .glad)
                try await says(l(fare > 600 ? "dear" : "fair"))
            case .rice: try await rice()
            }
            if instead { try await says(hers("what")) }
            try await stage.pause(0.65)
        }
        isFamily = Double(warmth) >= max(5, Double(most) * 0.72); isOver = true
        look = isFamily ? score.close : score.far
        stage.pose(isFamily ? .glad : .rest); stage.changed(); try await says(hers(isFamily ? "warm" : "cool"))
    }

    /// What she says: to a guest, or to her own child.
    private func hers(_ k: String) -> Line { learner.isAtHome ? content.lines["own." + k] ?? l(k) : l(k) }
    private var greeting: String {
        let her = learner.address(.mother, in: content)
        if her?.kind == .typed { return "The voice leaves out \(her!.ne), so that part is yours." }
        return her?.isUnsure == true ? learner.family("Practise with आमा for now, and ask your partner which word to use.") : "Say hello and one more word."
    }

    private func rice() async throws {
        offers += 1; try await says(hers(offers < 2 ? "rice" : "more")); stage.pose(.serve)
        let stop = pick("stop"), yes = strength("huncha") > 0
        var more = stop == nil
        if let stop, yes { more = try await stage.choose([Choice(content.want["stop"]!, strength(stop.id) == 0 ? "new" : "", meaning: "stop"), Choice(content.want["more"]!, helpings > 2 ? "can you?" : "", meaning: "yes")]) == 1 }
        let i = more ? content["huncha"]! : stop!
        let r = try await line(i, hint: strength(i.id) == 0 ? "The ladle's already full. Stop her." : "", cue: more ? "Agree to more" : nil)
        var level = r.level ?? .word
        if let x = r.instead { if x.id == "huncha" { more = true } else { level = x.level } }
        most += 2
        if more { try await fill(); warm(1, "She fills your plate."); stage.pose(.glad) }
        else if level == .word, offers < 3 { try await fill(); warm(1, "One word isn't enough to stop her.") }
        else {
            stage.pose(level > .word ? .glad : .rest)
            warm(level == .sentence ? 2 : 1, level == .sentence ? "Praise first, then refuse. She puts the ladle down." : level == .phrase ? "She puts the ladle down. For now." : "She gives up.")
        }
    }
    private func fill() async throws { stage.pose(.serve); try await stage.pause(1.1); helpings = min(4, helpings + 1); stage.changed(); try await stage.pause(1.2) }

    public func walkHome() async throws {
        if learner.terms["father"] != Asking.nobody, strength("aama") > 0, let i = content["buba"], !(strength("buba") > 2 && learner.memory["buba"]!.due > today) {
            _ = try await line(i, hint: learner.family(strength("buba") > 0 ? "He's at the door as you leave." : "Your partner's father sees you to the door. Say namaste to him too.", in: content), cue: learner.family("Say goodbye to the father", in: content), as: Line(ne: "नमस्ते बुबा।", ro: "namaste bubā.", en: learner.family("goodbye, father", in: content)), lead: "नमस्ते")
        }
        try await repair(learner.family("On the walk home. ", in: content))
        learner.finish("dinner", good: isFamily, tonight: tonight, misses: said.filter { $0.how == .missed }.count, today: today, in: content); save(learner)
    }

    public var verdict: String {
        (isFamily ? score.closeEnd : score.farEnd) + " "
            + (helpings > 3 ? "You can hardly stand up." : helpings > 1 ? "You left full." : "And you escaped the second helping.")
            + (isFamily ? "" : " \(score.tip) “\(learner.address(.mother, in: content)?.ne ?? "आमा")” at the end of a sentence does a lot.")
    }
}
