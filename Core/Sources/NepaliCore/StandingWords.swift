import Foundation

/// What the app says about where someone stands. Only what the record shows, in plain words, and never praise.
public extension Standing {
    static func can(_ ids: [String], _ c: Situations = .shared) -> String { Course.joined(ids.map { c.ability($0).can }) }

    /// After the first visit.
    func headline(_ c: Situations = .shared) -> String {
        switch kind(c) {
        case .unheard: "I haven't heard you yet, and that's fine."
        case .start: level("ate", c) > 2 ? "You can say you've eaten. It starts there." : "You start at the very beginning."
        case .listener: "You follow more than you say."
        case .quick: "You held your own the whole time."
        case .some: "You have a good start."
        case .quiet: "You know more than I've heard."
        }
    }
    struct Row: Equatable, Sendable, Identifiable { public var text: String, note: String; public var id: String { note } }
    /// Everything they can do so far, the surest first.
    func rows(_ c: Situations = .shared) -> [Row] {
        func at(_ n: Int, _ keep: (Ability) -> Bool = { _ in true }) -> [String] { c.can.filter { level($0) == n && keep($0) }.map(\.id) }
        return [(at(4), "On your own, in different scenes"), (at(3), "On your own"), (at(2, isQuiet), "Silently. I haven't heard you say it yet"), (at(2) { !isQuiet($0) }, "With a little help"), (at(1), "You follow it, and don't say it yet")]
            .filter { !$0.0.isEmpty }.map { Row(text: Self.can($0.0, c).capitalisedFirst, note: $0.1) }
    }
    /// Why this scene is the one that comes now.
    func why(_ o: Offer, _ c: Situations = .shared) -> String {
        if o.reason == .new, seen.isEmpty, let s = c[o.id] {
            let k = kind(c), they = s.who.they
            if k == .listener { return "You follow a lot, so \(they) talks a lot. Your own answers stay short." }
            if k == .quick, s.lead == 3 { return "You answer well. This time you're the one who has to ask." }
        }
        let ids = Array(o.about.prefix(2)), what = Self.can(ids, c)
        switch o.reason {
        case .mute: return "You already follow this. Here you get to say it: \(what)."
        case .new: return "You're ready to \(what)."
        case .move: return "You can \(what). Here you need it in another situation."
        case .old: return "It's been a few scenes since you had to \(what)."
        case .again: let help = ids.filter { level($0, c) < 3 }; return help.isEmpty ? "You can do all of this. It's here to keep it." : "You've done this with help: \(Self.can(help, c)). This time with less."
        }
    }
    /// How a scene went: what is further along than before it.
    func ending(since b: Standing, _ c: Situations = .shared) -> (title: String, text: String) {
        let up = c.can.filter { level($0) > b.level($0) }; func at(_ n: Int) -> [String] { Array(up.filter { level($0) == n }.map(\.id).prefix(2)) }
        if !at(4).isEmpty { return ("You can \(Self.can(at(4), c)), and not just once.", "It worked again in another scene, so it's yours.") }
        if !at(3).isEmpty { return ("You can \(Self.can(at(3), c)) on your own now.", at(2).isEmpty ? "" : "Next time with less help.") }
        if !at(2).isEmpty { return ("New: \(Self.can(at(2), c)).", "Next time with less help.") }
        return ("You stayed with it.", "")
    }
}
