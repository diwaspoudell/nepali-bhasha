import Foundation

/// The taxi rank: three drivers left tonight, each with a lowest fare you can't see and patience you can.
@MainActor public final class Taxi: SceneRun {
    public enum Phase: Sendable { case asking, catching, bargaining, done }
    public private(set) var driver = 0, fare = 0, patience = 0, phase = Phase.asking, isOver = false, lost = false
    /// The first price anyone named, and the lowest this driver would take.
    public private(set) var top = 0, floor = 0
    let hard: Bool
    private var first = 0, soft = 0, turns = 0, catches = 0, walked = false, named = false, taughtLast = false, lastMove: Move?

    enum Move: String, CaseIterable { case soft, name, offer, walk, yes }

    public init(learner: Learner, today: Int, stage: Stage, content: Content = .shared, random: @escaping () -> Double = { .random(in: 0..<1) }) {
        hard = learner.evenings.contains { $0.scene == "taxi" && $0.good }
        super.init("taxi", learner: learner, today: today, stage: stage, content: content, random: random)
        newDriver()
    }
    private func newDriver() {
        patience = hard ? 3 : 4; floor = 400 + 50 * Int(random() * 4) + (hard ? 50 : 0)
        fare = 0; first = 0; soft = 0; walked = false; named = false; turns = 0; phase = .asking
    }

    /// What his posture says about his patience.
    public var mood: Pose { patience < 2 ? .door : patience < 3 ? .away : patience < 4 ? .wait : .open }
    public var moodText: String { content.moods[max(0, min(4, patience))] }
    public var isGood: Bool { !lost && fare <= floor + 100 }

    public func play() async throws { try await bargain(); try await ride() }

    public func bargain() async throws {
        try await askTerm("driver", "What do you call a taxi driver?", hint: "A family word, a polite one, or none at all — the app won't guess. Pick one, or type your own.")
        while !isOver {
            if phase == .asking {
                fare = 0; stage.pose(.wait); stage.changed(); try await stage.pause(0.7)
                try await says(l("taxi.open"), pose: .open)
                let firstEver = strength("kati") == 0
                let r = try await line(pick("ask") ?? content["kati"]!, hint: firstEver ? "You have 1,000 rupees. You need one word." : driver > 0 ? "A new driver. Start again." : "")
                if r.instead != nil { try await says(l("what"), pose: .lean); continue }
                fare = (r.level == .word ? 900 : 800) + (hard ? 100 : 0) - (driver == 1 ? 50 : 0); first = fare
                if top == 0 { top = fare }
                try await name(); continue
            }
            if patience < 1 { try await gone(); continue }
            turns += 1
            // what makes sense now, and which of it this learner can say
            var can: [Move: Item] = [:]
            if self.soft < 4 { can[.soft] = pick("soft") }
            if soft > 0 {
                if !named, learner.terms["driver"] != "No term" { can[.name] = pick("name") }
                can[.offer] = pick("offer")
                if !walked { can[.walk] = pick("walk") }
            }
            if strength("huncha") > 0 || soft > 0 || can[.soft] == nil { can[.yes] = content["huncha"] }
            let novice = [Move.soft, .offer, .walk].filter { strength(can[$0]?.id) > 1 }.count < 2 && learner.evenings.isEmpty
            if novice {
                guard let wanted = coached(can) else { try await taken(); continue }
                let f = can[wanted] == nil ? .yes : wanted
                let hint = switch f {
                case .soft: soft > 0 ? "He moved. Push again." : "\(fare) is about double. Tell him."
                case .name: "He's stiffening. This one word warms him up."
                case .offer: "Stop answering him. Name a price yourself."
                case .walk: "Turn away and see what he does."
                case .yes: fare < first ? "\(fare), down from \(first). You can live with that." : "It's late. Take it."
                }
                try await move(f, can[f] ?? content["huncha"]!, hint)
            } else {
                let rows = Move.allCases.filter { can[$0] != nil }
                let n = rows.count < 2 ? 0 : try await stage.choose(rows.map { m in
                    m == .yes ? Choice("Get in for \(fare)") : Choice(term(forScene: "taxi")?.term.adapt(content.want[m.rawValue]!, for: "driver") ?? content.want[m.rawValue]!, strength(can[m]!.id) == 0 ? "new" : m == .walk ? "works once" : "")
                })
                try await move(rows[n], can[rows[n]]!, "")
            }
        }
    }

    /// The first evening: one move at a time, and the same words come round again with the next driver. Nil when others take this taxi.
    private func coached(_ can: [Move: Item]) -> Move? {
        let quick = learner.pace == .quick, enough = turns > (quick ? 9 : driver < 2 ? 2 + driver * 2 : 7)
        if enough, driver < 2, !quick, lastMove != .walk { return nil } // nobody takes the taxi you were just called back to
        let rest = [Move.name, .offer, .walk]
        let new = rest.first { can[$0].map { strength($0.id) == 0 } ?? false }
        let again = [Move.offer, .walk].first { m in can[m].map { strength($0.id) > 0 } ?? false && lastMove != m }
        let f: Move
        if soft == 0 { f = .soft }
        else if fare <= floor || patience < 2 || enough { f = .yes }
        else if !taughtLast, let new, driver > 0 || quick || soft > 1 { f = new }
        else if can[.soft] != nil, soft < 3, lastMove != .soft { f = .soft }
        else { f = again ?? (can[.soft] != nil && soft < 3 ? .soft : new ?? .yes) }
        taughtLast = can[f].map { strength($0.id) == 0 } ?? false; lastMove = f
        return f
    }

    /// He names a fare, and you have to catch it.
    private func name(after before: Line? = nil) async throws {
        phase = .catching; stage.changed()
        let isFirst = strength("fares") == 0 && catches == 0; catches += 1
        let pose: Pose = before == nil ? .open : before == l("taxi.back") ? .call : .shrug
        if let before { try await says(before, content.fare(fare), pose: pose, hidingLast: true) } else { try await says(content.fare(fare), pose: pose, hidingLast: true) }
        let near = shuffled([-200, -100, -50, 50, 100].map { fare + $0 }.filter { $0 >= 350 && $0 <= 1000 }).prefix(isFirst || learner.pace == .slow ? 1 : 2)
        let options = shuffled([fare] + near)
        let n = try await stage.pick("What did he say?", options, hint: hint(isFirst ? "Listen for the fare. The speaker plays it again." : "")), ok = options[n] == fare
        learner.listened(ok, first: isFirst, today: today, in: content); save(learner)
        phase = .bargaining; stage.pose(mood); stage.changed()
        if !ok {
            let again = !learner.evenings.isEmpty
            if again { patience -= 1; stage.changed() }
            message = "He said \(fare)." + (again ? " He doesn't like repeating himself." : "")
        }
    }
    private func round50(_ n: Double) -> Int { Int((n / 50 + 0.5).rounded(.down)) * 50 }
    private func lower(to n: Double) -> Bool { let was = fare; fare = max(floor, min(fare, round50(n))); return fare < was }

    private func move(_ wanted: Move, _ item: Item, _ hint: String) async throws {
        var f = wanted, bid = 0, r: Result
        switch f {
        case .offer:
            var o: [Int] = []
            if strength("five") > 0 { for k in [0.52, 0.66, 0.82] { let n = max(400, round50(Double(fare) * k)); if !o.contains(n), n < fare { o.append(n) } } } else { o = [500] }
            bid = o.count > 1 ? o[try await stage.pick("How much will you pay?", o, hint: self.hint(hint))] : o.first ?? floor
            let polite = item.level != .word, x = content.offer(bid, politely: polite)
            r = try await line(item, hint: o.count > 1 ? "" : hint, cue: polite ? "Ask him to settle for \(bid)" : "Say \(bid)", as: x, tiles: Item.words(x.ne, x.ro), offer: true)
        case .yes: r = try await line(item, hint: hint, cue: "Agree")
        default: r = try await line(item, hint: hint)
        }
        var level = r.level ?? .word
        if let i = r.instead { // they said another line they know: that's the move they made
            guard let m = Move(rawValue: i.family), m != .offer else { try await says(l("what"), pose: .lean); return }
            f = m; level = i.level
        }
        switch f {
        case .soft:
            soft += 1; if soft > 1 { patience -= 1 }
            let ok = soft < 4 && lower(to: Double(fare) - [50, 100, 150][level.rawValue] / (soft > 2 ? 2 : 1))
            stage.pose(.shrug)
            if ok { try await name(after: l("taxi.soft1")) } else { try await says(l("taxi.soft2"), pose: mood) }
        case .name:
            named = true; patience = min(4, patience + 1); stage.changed(); try await says(l("tell"), pose: .open)
        case .offer:
            if bid >= floor + 50 || (bid >= floor && bid >= fare - 50) { fare = bid; stage.changed(); try await board() }
            else if bid >= floor - 50 { patience -= 1; if lower(to: Double(fare + bid) / 2) { try await name(after: l("taxi.no")) } else { try await says(l("taxi.no"), pose: .shrug) } }
            else { patience -= 2; stage.changed(); try await says(l("taxi.rude"), pose: .away) }
        case .walk:
            walked = true
            if patience < 2 { patience = 0; return }
            stage.pose(.away); try await stage.pause(1.3); patience = max(2, patience)
            let ok = lower(to: Double(fare - 150)); stage.pose(.call)
            if ok { try await name(after: l("taxi.back")) } else { try await says(l("taxi.back"), pose: .call) }
        case .yes: try await board()
        }
        stage.changed()
    }
    private func board() async throws { isOver = true; phase = .done; stage.changed(); try await says(l("taxi.yes"), pose: .open) }
    private func taken() async throws { stage.pose(.away); try await stage.tap("Try the next taxi", hint: hint("Two people get in ahead of you. There's another driver behind him.")); driver += 1; newDriver() }
    private func gone() async throws {
        stage.pose(.door); stage.changed(); try await says(l("taxi.gone"), pose: .door)
        if driver > 1 { isOver = true; lost = true; fare = 1000; stage.changed(); try await stage.tap("Go to the counter", hint: hint("That was the last driver. The counter sells a fixed ride for 1,000.")) }
        else { try await stage.tap("Try the next taxi", hint: hint(driver > 0 ? "One driver left." : "He's gone. Two left.")); driver += 1; newDriver() }
    }

    public func ride() async throws {
        try await repair("Lights go by. "); try await says(l("here"))
        learner.finish("taxi", good: isGood, fare: fare, tonight: tonight, misses: said.filter { $0.how == .missed }.count, today: today, in: content); save(learner)
    }

    /// The fare, and what to try next time.
    public var verdict: String {
        if lost { return "All three drivers left without you, so you paid the counter's fixed fare. Watch how he stands. When he turns to the door, take the fare or lose it." }
        return (top > fare ? "Down from \(top)." : "The first price he named.") + " His lowest was \(floor). " + (fare > floor + 50 ? "He had room to go lower." : fare > floor ? "That was close." : "He had nothing more to give.")
    }
}
