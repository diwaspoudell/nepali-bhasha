import Foundation

/// Someone the learner calls by a family word. Families differ, so the word is asked and never assumed.
public enum Person: String, Codable, Sendable, CaseIterable { case mother, father, driver }

/// A word people use, or one answer to a question about the family.
public struct Naming: Codable, Hashable, Sendable, Identifiable {
    public var id: String, ne: String, ro: String, en: String?, sounds: [[String]], also: [String]
}

/// The question that asks for a word, with what families are known to say.
public struct Asking: Codable, Hashable, Sendable, Identifiable {
    public var id: String { key }
    /// "host" for whose family it is, or a person's raw value.
    public var key: String, ask: String, hint: String
    /// The hint when it's asked again about someone else.
    public var again: String?
    /// The answer "not sure yet", where practising with the usual word makes sense.
    public var skip: String?
    /// The answer that there's no word to use, or nobody to use it with.
    public var none: String?
    public var canType: Bool, options: [Naming]
    /// The item that teaches the word, and its English as the course writes it.
    public var item: String?, english: String?

    /// What gets remembered for the two answers that aren't a word.
    public static let unsure = "?", nobody = "-"
    /// Typed text as it's remembered: a known word in any usual spelling becomes that word, so its recordings are used.
    public func value(typed text: String) -> String {
        let t = text.split(whereSeparator: \.isWhitespace).joined(separator: " "), k = t.lowercased()
        return options.first { $0.ne == t || $0.also.contains(k) }?.id ?? t
    }
}

/// The word a learner uses for one person.
public struct Address: Sendable, Equatable {
    public enum Kind: Sendable { case usual, picked, typed, nobody }
    public var ne: String, ro: String, en: String?, sounds: [[String]], kind: Kind, isUnsure = false

    init(_ o: Naming, usual: Bool, unsure: Bool = false) { ne = o.ne; ro = o.ro; en = o.en; sounds = o.sounds; kind = usual ? .usual : .picked; isUnsure = unsure }
    init(typed t: String) { ne = t; ro = t; sounds = Self.split(t); kind = .typed }
    private init() { ne = ""; ro = ""; sounds = []; kind = .nobody }
    static let nobody = Address()

    /// Pieces to build a typed word from, in Nepali or in Latin letters. They have no romanisation of their own.
    static func split(_ t: String) -> [[String]] {
        let nepali = t.unicodeScalars.contains { (0x0900...0x097F).contains($0.value) }, latin = t.range(of: "[a-zA-Z]", options: .regularExpression) != nil
        let pattern = nepali
            ? "(?:[\\u0904-\\u0939\\u0958-\\u0961]\\u093c?\\u094d)*[\\u0904-\\u0939\\u0958-\\u0961]\\u093c?[\\u093e-\\u094c\\u0962\\u0963]*[\\u0900-\\u0903\\u094d]*"
            : "[^aeiou\\s]*[aeiou]+(?:[^aeiou\\s]+(?=\\s|$))?|[^aeiou\\s]+"
        guard !(nepali && latin), let r = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { return t.split(separator: " ").map { [String($0), ""] } }
        let s = t as NSString, found = r.matches(in: t, range: NSRange(location: 0, length: s.length)).map { [s.substring(with: $0.range), ""] }
        return found.isEmpty ? [[t, ""]] : found
    }
}

public extension Asking {
    var usual: Naming { options[0] }

    /// One text with a learner's word in place of the written one.
    func put(_ a: Address, in text: String) -> String {
        guard a.kind != .usual, !text.isEmpty, let e = english else { return text }
        var x = text
        func swap(_ from: String, _ to: String) { x = x.replacingOccurrences(of: from, with: to, options: .literal) }
        if a.kind == .nobody {
            for c in ["।", ",", "?"] { swap(" \(usual.ne)\(c)", c) }
            for c in [".", ",", "?"] { swap(" \(usual.ro)\(c)", c) }
            for c in [", and call him \(e)", ", \(e)"] { swap(c, "") }
            return x
        }
        // a । after Latin letters reads as an l, so the line ends in a full stop
        if a.kind == .typed, let last = a.ne.unicodeScalars.last, !(0x0900...0x097F).contains(last.value) { swap(usual.ne + "।", a.ne + ".") }
        swap(usual.ne, a.ne); swap(usual.ro, a.ro)
        if let en = a.en { swap("older brother", en) }
        // "brother" in the English becomes "uncle", or the learner's own word
        if let g = a.kind == .typed ? a.ne : a.en?.split(separator: " ").last.map(String.init) { swap(", \(e)", ", \(g)"); swap("“\(e)”", "“\(g)”"); swap("him \(e)", "him \(g)") }
        return x
    }
}

public extension Content {
    func asking(_ p: Person) -> Asking { terms.first { $0.key == p.rawValue }! }
    var host: Asking { terms.first { $0.key == "host" }! }
}

public extension Learner {
    /// What this learner calls someone. Nil until they've been asked.
    func address(_ p: Person, in c: Content = .shared) -> Address? {
        guard let v = terms[p.rawValue] else { return nil }
        let q = c.asking(p)
        if v == Asking.nobody { return .nobody }
        if v == Asking.unsure { return Address(q.usual, usual: true, unsure: true) }
        return q.options.first { $0.id == v }.map { Address($0, usual: $0.id == q.usual.id) } ?? Address(typed: v)
    }
    /// A word changed by hand. For drivers it holds for all of them. Another family has its own words, so those are asked again.
    mutating func change(_ word: String, for key: String) {
        if key == "host", word != terms[key] { forgetTerm(Person.mother.rawValue); forgetTerm(Person.father.rawValue) }
        setTerm(key, word)
        if key == Person.driver.rawValue { for n in 0..<3 { setTerm(key + String(n), word) } }
    }
    /// The word an item is about, once it's known: the item that teaches "mother" teaches this learner's own word.
    func address(taughtBy i: Item, in c: Content = .shared) -> Address? {
        Person.allCases.first { c.asking($0).item == i.id }.flatMap { address($0, in: c) }
    }
    /// A text of the course with this learner's words in it.
    func mine(_ text: String, in c: Content = .shared) -> String {
        Person.allCases.reduce(text) { t, p in address(p, in: c).map { c.asking(p).put($0, in: t) } ?? t }
    }
    func mine(_ l: Line, in c: Content = .shared) -> Line { Line(ne: mine(l.ne, in: c), ro: mine(l.ro, in: c), en: mine(l.en, in: c)) }
    /// An item as this learner says it.
    func said(_ i: Item, in c: Content = .shared) -> Item {
        var x = i; x.ne = mine(i.ne, in: c); x.ro = mine(i.ro, in: c); x.en = mine(i.en, in: c); x.ask = mine(i.ask, in: c)
        return x
    }
    /// Someone learning for their own parents, who are no strangers and treat nobody as a guest.
    var isAtHome: Bool { terms["host"] == "own" }
    /// The app's own words for whoever is cooking: a partner's family, a friend's, or the learner's own.
    func family(_ text: String, in c: Content = .shared) -> String {
        if terms["host"] == "friend" { return text.replacingOccurrences(of: "partner", with: "friend") }
        return isAtHome ? c.own.reduce(text) { $0.replacingOccurrences(of: $1[0], with: $1[1]) } : text
    }
    func score(in c: Content = .shared) -> Score { c.score[isAtHome ? "own" : "guest"]! }

    /// The recording to play for a line on screen: with the learner's word if there is one, without the word rather than with a wrong one, or none.
    func aloud(_ shown: String, in c: Content = .shared, voices: Voices = .shared) -> String? {
        if voices.has(shown) { return shown }
        let x = Person.allCases.reduce(shown) { t, p in
            guard let a = address(p, in: c), a.kind == .typed else { return t }
            return t.replacingOccurrences(of: " " + a.ne + ".", with: "।", options: .literal).replacingOccurrences(of: " " + a.ne, with: "", options: .literal)
        }
        return voices.has(x) ? x : nil
    }
    /// The stored lines a spoken one is compared with. A typed word has no recording, so there any family's word counts and only the rest is checked.
    func heard(as written: String, in c: Content = .shared, voices: Voices = .shared) -> [String] {
        Person.allCases.reduce([written]) { lines, p in
            let q = c.asking(p)
            return lines.flatMap { x -> [String] in
                guard let a = address(p, in: c) else { return [x] }
                guard a.kind == .typed, x.contains(q.usual.ne) else { return [q.put(a, in: x)] }
                return q.options.map { q.put(Address($0, usual: $0.id == q.usual.id), in: x) } + [q.put(.nobody, in: x)]
            }
        }.filter { voices.shapes[$0] != nil }
    }
}
