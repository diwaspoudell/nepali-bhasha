import Foundation

/// The part of choosing the next scene that Apple's model has a say in. The rules make the list, and the model may put one of the first few on top,
/// by reading what the learner wants. It can't add a scene, and it never sees or writes Nepali.
public enum Choosing {
    /// What the model may pick from: the first three that are worth as much as the best one. A single one is no choice.
    public static func allowed(_ o: [Standing.Offer]) -> [Standing.Offer] {
        guard let best = o.first, !best.isOver else { return [] }
        let a = Array(o.filter { ($0.fresh > 0) == (best.fresh > 0) && !$0.isOver }.prefix(3)); return a.count > 1 ? a : []
    }
    /// The offers with its pick first. Anything else than one of the allowed changes nothing.
    public static func ordered(_ o: [Standing.Offer], pick: String?) -> [Standing.Offer] {
        guard let p = allowed(o).first(where: { $0.id == pick }) else { return o }
        return [p] + o.filter { $0.id != p.id }
    }
    /// Only someone who has said what they want gives it something to go by.
    public static func isWorthAsking(_ f: Family) -> Bool { !allowed(f.standing.next()).isEmpty && (f.wish.wants?.isEmpty == false || !f.wish.words.isEmpty || !f.wish.people.isEmpty || f.wish.date != nil) }

    /// Everything it gets to read, in English.
    public static func brief(_ f: Family, _ c: Situations = .shared, _ course: Course = .shared) -> String {
        let w = f.wish; var a: [String] = []
        if !w.people.isEmpty { a.append("They want to talk to \(Course.joined(w.people.map(course.label))).") }
        if let x = w.wants, !x.isEmpty { a.append("They want to talk about \(Course.joined(x.map { t in course.wants.first { $0.id == t }?.text ?? t })).") }
        if let d = w.date { a.append("They are getting ready for this: \(d.what).") }
        if !w.words.isEmpty { a.append("In their own words: “\(w.words)”") }
        return "About them:\n" + a.joined(separator: "\n") + "\n\nScenes, the one the course would take first:\n" + allowed(f.standing.next(c)).map { o in let s = c[o.id]!; return "\(o.id): \(s.title). \(s.where_) They learn to \(Standing.can(c.abilities(s), c))." }.joined(separator: "\n")
    }
}
