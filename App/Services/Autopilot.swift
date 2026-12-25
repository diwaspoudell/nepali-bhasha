import NepaliCore
import SwiftUI

#if DEBUG
/// Plays the app by itself so that every screen can be photographed. Set BOT to quick, some or slow, SCENE to where it
/// starts, and SHOTS to a folder on the Mac. It asks for a picture by writing a file there, and waits until it's gone.
@MainActor enum Autopilot {
    private static let env = ProcessInfo.processInfo.environment
    private static var kind: String? { env["BOT"] }
    private static var number = 0, slips = 0, times: [String: Int] = [:], go: (String) -> Void = { _ in }

    /// False when a test run opens something else than what people see first.
    static var opens: Bool { kind == nil || env["SCENE"] == "calls" }
    static func start(_ store: Store, go g: @escaping (String) -> Void, call: @escaping () -> Void) {
        guard kind != nil else { return }
        go = g; Player.shared.isSilent = env["LIVE"] == nil
        if env["SCENE"] == "calls" { taking = call; return }
        go("arrival")
        Task {
            await photo("open")
            if env["SCENE"] == "pages" { return await pages(store) }
            if env["SCENE"] == "new" { return await newStart(store) }
            go(env["SCENE"] ?? "taxi")
        }
    }
    static func play(_ n: Night) {
        guard kind != nil else { return }
        n.play.isFast = env["LIVE"] == nil
        Task {
            var last = ""; let began = Date.now
            while !n.isOver, Date.now.timeIntervalSince(began) < 900 {
                await rest(0.12); let now = name(n.play)
                guard !now.isEmpty else { last = ""; continue }
                if now != last { last = now; await rest(0.45); if name(n.play) == now { await photo(n.scene + "-" + now) } }
                act(n)
            }
            guard n.scene != "seat" else { return }
            await rest(1.6); await photo("after"); await tour()
        }
    }
    private static var taking: () -> Void = {}, calls = 0

    /// Takes calls by itself. BOT is who's on the phone: quick, some (wrong lines first), slow (everything goes wrong), silent, or muted. MOST calls, then the home screen.
    static func play(_ c: Calling) {
        guard let kind, env["SCENE"] == "calls" else { return }
        calls += 1; c.isFast = env["LIVE"] == nil; let n = calls; var tries: [Mine: Int] = [:]
        c.stand = { y in
            await photo("\(n)-listening-\(y.want.rawValue)"); await rest(0.1); tries[y.want, default: 0] += 1; let t = tries[y.want]!
            return switch kind { case "quick": .line(y.want); case "silent": .nothing; case "slow": t % 2 == 0 ? .nothing : .other; default: t < 2 ? .line(y.want == .namaste ? .fine : .namaste) : .line(y.want) }
        }
        Task {
            var last = ""; let began = Date.now
            while Date.now.timeIntervalSince(began) < 300, n == calls {
                await rest(0.12); let now = "\(c.panel)\(c.text)\(c.put.count)"
                switch c.panel {
                case .choose(let o):
                    guard now != last else { continue }
                    await rest(0.5); last = now; await photo("\(n)-" + (o.first?.id ?? ""))
                    if o.contains(where: { $0.id == "stop" }), n >= Int(env["CALLS"] ?? "2")! { c.press("stop"); return await ending() }
                    c.press(kind == "muted" && o.contains { $0.id == "mute" } ? "mute" : o[0].id)
                case .meet: guard now != last else { continue }; last = now; await rest(0.5); await photo("\(n)-who"); await rest(0.2); c.met(env["WHO"] ?? "partner's mother", env["WORD"] ?? "aama")
                case .build(let y):
                    let want = Item.words(y.line.ne, y.line.ne).map { $0[0] }
                    if c.put.isEmpty { await photo("\(n)-build-\(y.want.rawValue)") }
                    if c.put.count < want.count, let i = y.tiles.indices.first(where: { y.tiles[$0][0] == want[c.put.count] && !c.put.contains($0) }) { c.place(i); if c.put.count == want.count { await rest(0.3); await photo("\(n)-built-\(y.want.rawValue)"); c.press("sent"); await rest(0.3) } } else { c.press("sent"); await rest(0.3) }
                case .none: if c.text != CallText(), now != last { last = now; await photo("\(n)-says") } else if !c.over.isEmpty, c.lit > 0, now != last { last = now; await photo("\(n)-over") }
                default: break
                }
            }
        }
    }
    private static func ending() async {
        await rest(2); await photo("family"); go("new-path"); await rest(1.5); await photo("path"); go("family"); await rest(1); try? Data().write(to: folder.appending(path: "finished"))
    }
    /// The pages between evenings, for someone who has been at it for a few days.
    private static func pages(_ store: Store) async {
        let c = Content.shared, day = Learner.day()
        store.change { me in
            for (k, v) in ["host": "partner", "mother": "mami", "father": "Ramesh Ji", "driver": "dai"] { me.change(v, for: k) }
            var night = Tonight("taxi")
            for id in ["kati", "mahango", "dai", "pmahango", "five", "bhaigo", "aama", "mitho", "pugyo", "pmitho"] { for _ in 0..<2 { me.answer(c[id]!, .easy, today: day - 1, tonight: &night) } }
            me.finish("taxi", good: true, tonight: night, today: day - 1)
        }
        await tour()
    }
    /// The questions about the learner, what was understood and the path, for a few invented people.
    private static func newStart(_ store: Store) async {
        let picks: [Wish.Field: [String]] = [.people: ["grandmother", "uncle", "younger relative"], .how: ["both"], .wants: ["food and cooking", "health and feelings"], .date: ["wedding"], .knows: ["a few words"], .purpose: ["work"]]
        go("new-questions"); await rest(2.5)
        while let q = store.family.wish.next {
            await photo("q-\(q.field.rawValue)"); store.family { f in f.change { w in for v in picks[q.field] ?? [] { w.pick(v, in: q.field) } } }
            await rest(0.6); await photo("q-\(q.field.rawValue)-picked"); if store.family.wish.asked.count > 5 { break }
            go("new-path"); await rest(1.2); go("new-questions"); await rest(1.2)
        }
        store.family { $0.callword = "hajuraama"; $0.wish.words = "I want to talk to her before the wedding without anyone translating" }
        for t in ["new-understood", "new-path", "new-model"] { go(t); await rest(2.5); await photo(t) }
        store.family { $0 = Family(); $0.change { $0.pick("child", in: .people) } }; go("new-understood"); await rest(1); await photo("child-understood"); go("new-path"); await rest(1); await photo("child-path")
        store.family { $0 = Family(); $0.passed = [1]; $0.wish.purpose = "work" }; go("new-understood"); await rest(1); await photo("work-understood"); go("new-path"); await rest(1); await photo("work-path")
        try? Data().write(to: folder.appending(path: "finished"))
    }
    private static func tour() async {
        go("home"); await rest(2); await photo("home")
        for t in ["yours", "lens", "rehearse"] { go(t); await rest(2); await photo(t) }
        go("home"); await rest(1.5); await photo("home"); try? Data().write(to: folder.appending(path: "finished"))
    }
    private static func name(_ p: Play) -> String {
        switch p.panel {
        case .none: ""
        case .tap: "tap"; case .numbers: "numbers"; case .words: "words"; case .choose: "choose"; case .asking(let q): "ask-" + q.key
        case .make(let m): m.isDone || m.isBusy ? "" : "make" + (m.isShown ? "-shown" : "") + (m.isBuilding ? "-build" : "-speak") + (m.trouble == nil ? "" : "-trouble")
        }
    }
    private static func act(_ n: Night) {
        let p = n.play; slips += 1; let right = kind == "quick" || (kind == "slow" ? slips % 2 == 0 : slips % 5 != 0)
        switch p.panel {
        case .none: break
        case .tap: p.settle(0)
        case .numbers(_, let o, _): if case .taxi(let t) = n.run, let i = o.firstIndex(of: t.fare) { p.settle(right ? i : (i + 1) % o.count) } else { p.settle(o.count / 2) }
        case .words(_, let o, _): let i = Content.shared.seat.first { $0.asked == p.caption?.lines.first }.flatMap { q in o.firstIndex(of: q.asked.en) } ?? 0; p.settle(i)
        case .asking(let q): p.settle(answer(q))
        case .choose(let o): if case .taxi(let t) = n.run, t.patience < 2 || t.fare <= t.floor + 50 { p.settle(o.count - 1) } else { p.settle(number % max(1, o.count - 1)) }
        case .make(let m):
            if !m.isBuilding { m.isBuilding = true; p.prefersBuilding = true }
            else if m.isShown, m.prompt.isNew { m.isShown = false }
            else if m.used.isEmpty, !right, m.misses < 3, let w = m.order.indices.first(where: { m.order[$0][0] != m.next?[0] }) { p.place(w, m) }
            else if let next = m.next, let i = m.order.indices.first(where: { m.order[$0][0] == next[0] && !m.used.contains($0) }) { p.place(i, m) }
        }
    }
    /// NAMES picks how the family's words are answered: usual, another (a different one from the list), own (typed), unsure, or mine (the learner's own family).
    private static func answer(_ q: Asking) -> String {
        switch env["NAMES"] ?? "usual" {
        case "another": q.options[1].id
        case "mine": q.key == "host" ? "own" : q.options[2].id
        case "own": q.skip != nil ? q.value(typed: q.key == "father" ? "राजु बुवा" : "Sanu Maa") : q.options[1].id
        case "unsure": q.skip != nil ? Asking.unsure : q.options[0].id
        default: q.options[0].id
        }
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
        guard env["SHOTS"] != nil, times[s]! < 3, number < Int(env["MOST"] ?? "30")! || ["family", "path", "after", "home", "yours", "lens", "rehearse"].contains(s) else { return }
        number += 1; let n = "\(String(format: "%02d", number))-\(s)", f = folder.appending(path: "want-\(n)"); try? mine()?.write(to: folder.appending(path: "mine-\(n).jpg")); try? Data().write(to: f)
        for _ in 0..<600 where FileManager.default.fileExists(atPath: f.path) { await rest(0.1) }
    }
    private static func rest(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
}
#else
@MainActor enum Autopilot { static let opens = true; static func start(_: Store, go: (String) -> Void, call: () -> Void) {}; static func play(_: Night) {}; static func play(_: Calling) {} }
#endif
