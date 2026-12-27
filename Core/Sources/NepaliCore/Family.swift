import Foundation

/// What the family course remembers about one learner. Anything missing from an older save gets its starting value.
/// What a learner says of their own Nepali, before anyone has heard it.
public enum Speaks: String, Codable, CaseIterable, Identifiable, Sendable { case new, some, well; public var id: Self { self } }

public struct Family: Codable, Equatable, Sendable {
    public var wish = Wish()
    /// What they call the person on the call: a word's id, their own text, "?" for not sure yet. Absent until asked.
    public var callword: String?
    /// The calls they have taken without help.
    public var passed: [Int] = []
    /// What they have said so far, line by line.
    public var practice = Practice()
    /// Where they stand in the scenes. The first visit has happened once `hasVisited` is true.
    public var standing = Standing(), hasVisited = false
    /// Who the people in the scenes are in their own family, by voice. Asked the first time that someone turns up, never assumed.
    public var kin: [String: Relation] = [:]
    /// Lines whose turn they answered with something else that's true for them, like "not yet". The turn counts, and the line isn't shown as one they say.
    public var otherwise: Set<String> = []
    /// They answer silently, by putting the line together.
    public var isQuiet = false
    /// Their own word on how much Nepali they speak. Absent until asked at the first opening.
    public var speaks: Speaks?
    public init() {}
    public init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        wish = try c.decodeIfPresent(Wish.self, forKey: .wish) ?? Wish(); callword = try c.decodeIfPresent(String.self, forKey: .callword); passed = try c.decodeIfPresent([Int].self, forKey: .passed) ?? []
        practice = try c.decodeIfPresent(Practice.self, forKey: .practice) ?? Practice()
        standing = try c.decodeIfPresent(Standing.self, forKey: .standing) ?? Standing(); hasVisited = try c.decodeIfPresent(Bool.self, forKey: .hasVisited) ?? false
        kin = try c.decodeIfPresent([String: Relation].self, forKey: .kin) ?? [:]; otherwise = try c.decodeIfPresent(Set<String>.self, forKey: .otherwise) ?? []; isQuiet = try c.decodeIfPresent(Bool.self, forKey: .isQuiet) ?? false
        speaks = try c.decodeIfPresent(Speaks.self, forKey: .speaks)
    }
    public func word(in c: Course = .shared) -> Callword? { Callword(callword, for: c.relative(wish.lead?.who)) }

    /// One answer by tapping. Another person on the call means another word, so that is asked again.
    public mutating func change(_ work: (inout Wish) -> Void) {
        let who = wish.lead; work(&wish); if wish.lead != who { callword = nil }
    }
}

/// Someone from the scenes, as the learner knows them: which relative, and the word for them. The word is kept like every other: an id, their own text, or "?".
public struct Relation: Codable, Equatable, Sendable {
    public var who: String, word: String?
    public init(who: String, word: String? = nil) { self.who = who; self.word = word }
    public func callword(in c: Course = .shared) -> Callword? { who == "nobody" ? nil : Callword(word, for: c.relative(who)) }
}
public extension Course {
    /// Who somebody in a scene can be in the learner's family.
    func elders(they: String) -> [Relative] { let face = they == "he" ? "man" : "woman"; return who.filter { $0.face == face && $0.id != "nobody" } }
    func asking(_ r: Relative) -> Asking { Asking(key: r.id, ask: r.ask, hint: r.hint, again: nil, skip: "Not sure yet", none: nil, canType: true, options: r.words) }
}

/// The words on the learner's own pages: what was understood, and the path. Never a word for someone that they didn't choose.
public extension Course {
    struct Row: Identifiable, Equatable, Sendable { public var id: Wish.Field, name: String, text: String }

    /// Every field that has a say in which scene comes next, and which of them nobody has said yet.
    func rows(_ w: Wish) -> [Row] {
        let alone = isAlone(w)
        var a = [Row(id: .people, name: "You want to talk to", text: !w.people.isEmpty ? Self.joined(w.people.map(label)).capitalisedFirst : alone ? "Nobody yet, so an older relative to practise with" : "An older relative, until you say who"),
                 Row(id: .wants, name: "What about", text: w.wants.map { Self.joined($0.map { text(wants, $0) }).capitalisedFirst } ?? "Everyday family talk"),
                 Row(id: .date, name: "A day to be ready for", text: w.date.map { text($0).capitalisedFirst } ?? "None")]
        if w.people.isEmpty, let p = w.purpose { a.append(Row(id: .purpose, name: "Why", text: text(purposes, p).capitalisedFirst)) }
        return a
    }
    /// Said once, when what they want Nepali for isn't there yet.
    func missing(_ w: Wish) -> String? {
        w.purpose.flatMap { notReady[$0] }.map { "\($0) isn't ready yet. Everyday family talk comes first, and it carries over. I've kept what you asked for." }
    }
    /// Nobody to talk to, and no family behind it either, so nothing may say "your family".
    func isAlone(_ w: Wish) -> Bool { w.people.isEmpty && !["family", "friends", nil].contains(w.purpose) }
    func isMade(_ w: Wish) -> Bool { !w.people.isEmpty || w.wants?.isEmpty == false || w.date != nil }

    func opening(_ w: Wish) -> String {
        let about = w.wants.map { ", about " + Self.joined($0.map { text(wants, $0) }) } ?? ""
        if isAlone(w) { return "Everyday talk\(about), with an older relative to practise with." }
        return isMade(w) ? "Made for talking with \(w.people.isEmpty ? "your family" : Self.joined(w.people.map(label)))\(about)." : "Everyday family talk, from the first hello."
    }
    /// Why an older relative takes the first calls of someone who only wants to talk to children.
    func standIn(_ w: Wish) -> String? {
        guard !w.people.isEmpty, w.lead == nil else { return nil }
        return "Everyone learns the polite way first, so an older relative takes these four calls. The one with \(label(w.people[0])) comes right after them."
    }
    func order(_ w: Wish, _ r: Route) -> String {
        if let d = w.date, r.units.count > 4, r.units[4] == 11 { return "Plans and food come first, to be ready for \(text(d))." }
        return w.wants?.isEmpty == false ? "What you asked for comes first." : "Change your answers and this order changes with them."
    }
    /// Why a call stands where it does, or nothing where it simply comes next.
    func reason(_ n: Int, _ w: Wish, _ r: Route) -> String? {
        switch r.why[n] {
        case .want: topics.first { $0.value == n }.map { "You asked for \(text(wants, $0.key))" }
        case .date: "Before " + (w.date.map { text($0).replacing(" (?:in|around) .*", "") } ?? "the day")
        case .visits: "Because you meet face to face"
        case .young: "Because you talk to \(w.people.first.map(label) ?? "a child")"
        case .last: "Everything together"
        case .core, .next, nil: nil
        }
    }
    /// The question about what they call the person on the call.
    func asking(_ w: Wish) -> Asking {
        let r = relative(w.lead?.who)
        return Asking(key: "call", ask: r.ask, hint: r.hint, again: nil, skip: "Not sure yet", none: nil, canType: true, options: r.words)
    }
    /// The same questions as choices. Each has the value to keep and how the learner would say it.
    func choices(_ f: Wish.Field) -> [Choice] {
        switch f {
        case .people: who.filter { $0.id != "nobody" }.map { Choice(id: $0.id, text: $0.id == "someone else" ? "Someone else" : $0.label.replacing(#"\byour\b"#, "my").capitalisedFirst) }
        case .how: [Choice(id: "calls", text: "Mostly on calls"), Choice(id: "visits", text: "Face to face"), Choice(id: "both", text: "Both")]
        case .wants: wants.map { Choice(id: $0.id, text: $0.text.replacing("^your", "my").capitalisedFirst) }
        case .date: [Choice(id: "", text: "No"), Choice(id: "I visit them", text: "I'm visiting them"), Choice(id: "they visit us", text: "They're visiting us"), Choice(id: "wedding", text: "A wedding"), Choice(id: "festival", text: "A festival")]
        case .knows: [Choice(id: "nothing", text: "Nothing yet"), Choice(id: "a few words", text: "A few words"), Choice(id: "I understand more than I can say", text: "I understand more than I can say"), Choice(id: "I can chat a little", text: "I can chat a little")]
        case .purpose: purposes.map { Choice(id: $0.id, text: $0.text.capitalisedFirst) }
        }
    }
    func note(_ f: Wish.Field) -> String? { [.people: "One to three, the most important one first.", .wants: "Up to three, in your order. None is fine too."][f] }
}

public extension Wish {
    /// Where a choice stands among the ones picked: 1 for the first, nil when it isn't picked.
    func place(of v: String, in f: Field) -> Int? {
        func one(_ on: Bool) -> Int? { on ? 1 : nil }
        switch f {
        case .people: return people.firstIndex { $0.who == v }.map { $0 + 1 }
        case .wants: return wants?.firstIndex(of: v).map { $0 + 1 }
        case .date: return one(date == nil ? v.isEmpty && asked.contains(.date) : date!.what == v)
        case .how: return one(how == v)
        case .knows: return one(knows == v)
        case .purpose: return one(purpose == v)
        }
    }
    /// One tap on a choice.
    mutating func pick(_ v: String, in f: Field, today: Date = .now) {
        switch f {
        case .people: toggle(v)
        case .wants: toggle(want: v)
        case .date: date = v.isEmpty ? nil : Day(what: v, on: date?.on ?? Self.months(from: today)[2].day)
        case .how: how = v
        case .knows: knows = v
        case .purpose: purpose = v
        }
        if !asked.contains(f) { asked.append(f) }
    }
    /// The next twelve months, to pick roughly when.
    static func months(from today: Date = .now) -> [(name: String, day: String)] {
        let c = Calendars.utc.dateComponents([.year, .month], from: today)
        return (0..<12).map { i in let m = c.month! - 1 + i; return (String(Calendars.months[m % 12].capitalisedFirst.prefix(3)), String(format: "%04d-%02d-15", c.year! + m / 12, m % 12 + 1)) }
    }
}
