import NepaliCore
import SwiftUI

/// One visit to a place, from the first word to the way home.
@MainActor @Observable final class Night: Identifiable {
    enum Run { case taxi(Taxi), dinner(Dinner), seat }
    let run: Run, play: Play
    private(set) var isHeadingHome = false
    private(set) var isOver = false
    @ObservationIgnored private let store: Store
    @ObservationIgnored private let before: Set<String>
    @ObservationIgnored private var work: Task<Void, Never>?

    init(_ scene: String, store: Store) {
        self.store = store; before = Set(store.learner.memory.keys); let today = Learner.day()
        switch scene {
        case "taxi":
            let p = Play(.driver, store: store), t = Taxi(learner: store.learner, today: today, stage: p)
            p.whereNow = { .street(driver: t.driver) }; p.voicePitch = { [1, 0.92, 1.07][min(2, t.driver)] }; t.save = { store.keep($0) }; run = .taxi(t); play = p
        case "dinner":
            let p = Play(.mother, store: store), d = Dinner(learner: store.learner, today: today, stage: p)
            p.whereNow = { .house }; d.save = { store.keep($0) }; run = .dinner(d); play = p
        default: run = .seat; play = Play(.passenger, store: store)
        }
    }
    var scene: String { switch run { case .taxi: "taxi"; case .dinner: "dinner"; case .seat: "seat" } }
    var inks: Inks { switch run { case .taxi: .street; case .dinner: .house; case .seat: .sky } }

    /// `done` runs when the scene ends by itself, and not when the learner leaves.
    func start(_ done: @escaping () -> Void) {
        guard work == nil else { return }
        if scene != "seat" { Mind.shared.prepare(scene) }
        work = Task {
            do {
                switch run {
                case .taxi(let t):
                    play.reel.cut(to: .street(driver: 0)); Player.shared.setting(.street); try await t.bargain()
                    head(home: .ride, .ride); try await play.pause(0.6); try await t.ride()
                case .dinner(let d):
                    play.reel.cut(to: .house); Player.shared.setting(.yard); play.onKnock = { [play] in play.whereNow = { .kitchen }; Player.shared.setting(.kitchen) }
                    try await d.eat(); head(home: .house, .yard); try await play.pause(0.6); try await d.walkHome()
                case .seat:
                    play.reel.cut(to: .sky); Player.shared.setting(.cabin); try await play.pause(0.5)
                    let level = try await Seat(stage: play).play(); store.change { $0.begin(at: level, today: Learner.day()) }
                }
                isOver = true; Mind.shared.rest(); done()
            } catch { isOver = true }
        }
    }
    private func head(home p: Place, _ r: Room) { isHeadingHome = true; play.move(to: p); Player.shared.setting(r) }
    func leave() { work?.cancel(); play.leave(); Mind.shared.rest(); Player.shared.setting(nil) }

    /// Lines met for the first time tonight, longest first.
    var new: [Item] { Content.shared.items.filter { !$0.isListening && store.learner.strength($0.id) > 0 && !before.contains($0.id) }.sorted { $0.level > $1.level } }
    /// Each line said tonight, once, with how it went the last time.
    var said: [(ne: String, how: Answer?)] {
        let all: [(item: Item?, ne: String, how: Answer?)] = switch run { case .taxi(let t): t.said; case .dinner(let d): d.said; case .seat: [] }
        var order: [String] = [], last: [String: Answer?] = [:]
        for s in all { if last[s.ne] == nil { order.append(s.ne) }; last.updateValue(s.how, forKey: s.ne) }
        return order.map { ($0, last[$0]!) }
    }
}
