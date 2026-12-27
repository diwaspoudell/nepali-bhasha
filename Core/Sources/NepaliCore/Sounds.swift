import Foundation

/// Nepali letters to sounds, in the signs that the Piper voices were trained on. Written from the sound rules of the language, so the app needs no other program for it.
/// tools/talk/sounds.py does the same in Python, and the tests compare the two.
public enum Sounds {
    private static let consonants: [Unicode.Scalar: String] = ["क": "k", "ख": "kʰ", "ग": "ɡ", "घ": "ɡʰ", "ङ": "ŋ", "च": "c", "छ": "cʰ", "ज": "ɟ", "झ": "ɟʰ", "ञ": "n", "ट": "ʈ", "ठ": "ʈʰ", "ड": "ɖ", "ढ": "ɖʰ", "ण": "n", "त": "t", "थ": "tʰ", "द": "d", "ध": "dʰ", "न": "n", "प": "p", "फ": "pʰ", "ब": "b", "भ": "bʰ", "म": "m", "य": "j", "र": "ɾ", "ल": "l", "व": "w", "श": "s", "ष": "s", "स": "s", "ह": "h"]
    private static let vowels: [Unicode.Scalar: String] = ["अ": "ə", "आ": "aː", "इ": "ɪ", "ई": "iː", "उ": "ʊ", "ऊ": "uː", "ऋ": "ɾɪ", "ए": "eː", "ऐ": "ɛː", "ओ": "oː", "औ": "ɔː", "ऑ": "ɔː", "\u{93E}": "aː", "\u{93F}": "ɪ", "\u{940}": "iː", "\u{941}": "ʊ", "\u{942}": "uː", "\u{943}": "ɾɪ", "\u{947}": "eː", "\u{948}": "ɛː", "\u{94B}": "oː", "\u{94C}": "ɔː", "\u{949}": "ɔː"]
    private static let numbers = ["शून्य", "एक", "दुई", "तीन", "चार", "पाँच", "छ", "सात", "आठ", "नौ", "दश"]
    private struct Piece { var onset: String, vowel: String?; var nose: Character? = nil }

    private static func pieces(_ w: [Unicode.Scalar]) -> [Piece] {
        var out: [Piece] = [], i = 0
        while i < w.count {
            let c = w[i]; i += 1
            if let s = consonants[c] {
                if i < w.count, w[i] == "\u{93C}" { i += 1 }
                if i < w.count, w[i] == "\u{94D}" { out.append(Piece(onset: s, vowel: nil)); i += 1 } else if i < w.count, w[i].value > 0x93D, let v = vowels[w[i]] { out.append(Piece(onset: s, vowel: v)); i += 1 } else { out.append(Piece(onset: s, vowel: "ə")) }
            } else if let v = vowels[c] { out.append(Piece(onset: "", vowel: v)) } else if c == "\u{901}", !out.isEmpty { out[out.count - 1].nose = "~" } else if c == "\u{902}", !out.isEmpty { out[out.count - 1].nose = "N" }
        }
        return out
    }

    /// How words are said where the rules below don't get it right, from Google's Nepali word list for speech (CC BY 4.0). Made by tools/talk/said.py.
    private struct Said: Decodable { var words: [String: String], ends: [String: Bool], b: [String: String] }
    private static let said: Said = { do { return try JSONDecoder().decode(Said.self, from: Data(contentsOf: Bundle.module(named: "said"))) } catch { fatalError("said.json doesn't fit: \(error)") } }()
    private static let list = TalkRules.shared.file.sounds
    private static let keep = Set(list.keep), not = Set(list.not), both = Set(list.both), after = Set(list.after), maybe = Set(list.maybe)
    private static func string<S: Sequence>(_ u: S) -> String where S.Element == Unicode.Scalar { var v = String.UnicodeScalarView(); v.append(contentsOf: u); return String(v) }
    /// The word without its ending, when enough is left of it.
    private static func stem(_ w: [Unicode.Scalar]) -> [Unicode.Scalar]? {
        for e in list.endings where string(w).hasSuffix(scalars: e) { let t = Array(w.dropLast(e.unicodeScalars.count)); if pieces(t).count > 1 { return t } }
        return nil
    }
    private static func places(_ s: String) -> Set<Int> { Set(s.compactMap(\.wholeNumberValue)) }

    /// Which pieces lose the vowel that isn't written. What's known word by word goes first, then the word without its ending, then what most words with these last letters do.
    private static func silent(_ w: [Unicode.Scalar], order: Bool) -> Set<Int> {
        let s = pieces(w), n = s.count, spelt = string(w); if n < 2 { return [] }
        if spelt == "दिन" { return order ? [] : [1] }
        if keep.contains(spelt), order || !both.contains(spelt) { return [] }
        let rest = string(w.dropFirst()); if w[0] == "न", keep.contains(rest), !not.contains(rest) { return [] }
        if ["ि", "इ"].contains(where: { x in ["राख", "हाल"].contains { spelt.hasSuffix(scalars: x + $0) } }) { return [] }
        if let k = said.words[spelt] { return places(k) }
        if let t = stem(w) { return silent(t, order: false) }
        guard s[n - 1].vowel == "ə", !s[n - 1].onset.isEmpty, s[n - 1].nose == nil, s[n - 1].onset != "j", s[n - 1].onset != "h" else { return [] }
        for k in stride(from: min(5, w.count), to: 0, by: -1) { if let keeps = said.ends[string(w.suffix(k))] { return keeps ? [] : [n - 1] } }
        return s[n - 2].vowel == nil ? [] : [n - 1]
    }
    /// Which व are said b: विचार is bichār, अवस्था keeps its w.
    private static func asB(_ w: [Unicode.Scalar]) -> Set<Int> {
        if let k = said.b[string(w)] { return places(k) }
        if let t = stem(w) { return asB(t) }
        let s = pieces(w); return Set(s.indices.filter { i in let v = s[i].vowel; return s[i].onset == "w" && ((v != "aː" && v != "ə" && (i == 0 || s[i - 1].vowel != nil || v == nil)) || (i == 0 && v == "ə")) })
    }
    /// The word's pieces, without the vowels that nobody says, and व as it sounds.
    private static func shape(_ text: String, order: Bool) -> [Piece] {
        var w = text.precomposedStringWithCanonicalMapping.unicodeScalars.filter { $0 != "\u{200D}" && $0 != "\u{200C}" }.map { $0 }
        let start = Array("क्ष".unicodeScalars); func swap(_ a: String, _ b: String) { let x = Array(a.unicodeScalars), y = Array(b.unicodeScalars); var i = 0; while i + x.count <= w.count { if Array(w[i..<i + x.count]) == x { w.replaceSubrange(i..<i + x.count, with: y); i += y.count } else { i += 1 } } }
        swap("ज्ञ", "ग्य"); swap("क्ष", w.starts(with: start) ? "छ्य" : "क्छ")
        var s = pieces(w); if s.isEmpty { return s }
        for i in asB(w) { s[i].onset = "b" }
        for i in silent(w, order: order) { s[i].vowel = nil }
        if s[s.count - 1].nose == "N" { s[s.count - 1].nose = "~" } // सधैं is written for सधैँ
        return s
    }
    /// Whether a word that is both (बस, सुन) is the order here, and दिन is giving and not a day: that shows in what comes after it.
    private static func isOrder(_ t: [String], _ i: Int) -> Bool {
        let isOver = { (k: Int) in k >= t.count || "।?!,.…".unicodeScalars.contains(t[k].unicodeScalars.first!) }
        if t[i] == "दिन" { return i + 1 < t.count && list.give.contains { t[i + 1].hasPrefix(scalars: $0) } }
        return isOver(i + 1) || after.contains(t[i + 1]) || (maybe.contains(t[i + 1]) && isOver(i + 2))
    }

    /// A word in the signs the voices were trained with (espeak's for Nepali): ी is i at the end of a word, iː where the weight is and ɪː elsewhere, a vowel through the nose is never long, r before a consonant is rr.
    static func word(_ text: String, order: Bool = false) -> String {
        let s = shape(text, order: order), n = s.count
        let v = s.indices.filter { s[$0].vowel != nil }; if v.isEmpty { return s.map(\.onset).joined() }
        func isHeavy(_ i: Int) -> Bool { s[i].vowel!.unicodeScalars.count > 1 || s[i].nose != nil || (i + 1 < n && s[i + 1].vowel == nil) }
        let main = isHeavy(v[0]) || v.count < 2 || !isHeavy(v[1]) || (v[1] == v.last! && !s[v[1]].vowel!.unicodeScalars.contains("ː")) ? v[0] : v[1]
        var r = ""
        for (i, p) in s.enumerated() {
            var x = p.vowel ?? ""
            switch x { case "ə": if i == main { x = "ʌ" }; case "iː": if i != main { x = i == n - 1 ? "i" : "ɪː" }; case "uː": if i != main { x = "ʊ" }; case "ʊ": x = "u"; default: break }
            let next = i + 1 < n ? s[i + 1].onset.unicodeScalars.first : nil, isThin = p.nose == "~" || (p.nose == "N" && p.onset.isEmpty && !x.isEmpty && i > 0)
            if p.nose == "N", !isThin { x += next.map { "pbm".unicodeScalars.contains($0) } == true ? "m" : next.map { "kɡshjɾlw".unicodeScalars.contains($0) } == true ? "ŋ" : "n" } else if isThin, let f = x.unicodeScalars.first { var u = String.UnicodeScalarView(); u.append(f); u.append("\u{303}"); x = String(u) }
            let onset = p.onset == "ɾ" && p.vowel == nil && next != nil && next != "j" ? "rr" : p.onset
            r += onset + (i == main ? "ˈ" : "") + x
        }
        return r
    }

    private static let roman: [String: String] = ["k": "k", "kʰ": "kh", "ɡ": "g", "ɡʰ": "gh", "ŋ": "ng", "c": "ch", "cʰ": "chh", "ɟ": "j", "ɟʰ": "jh", "ʈ": "ṭ", "ʈʰ": "ṭh", "ɖ": "ḍ", "ɖʰ": "ḍh", "t": "t", "tʰ": "th", "d": "d", "dʰ": "dh", "n": "n", "p": "p", "pʰ": "ph", "b": "b", "bʰ": "bh", "m": "m", "j": "y", "ɾ": "r", "l": "l", "w": "w", "s": "s", "h": "h",
        "ə": "a", "aː": "ā", "ɪ": "i", "iː": "ī", "ʊ": "u", "uː": "ū", "ɾɪ": "ri", "eː": "e", "ɛː": "ai", "oː": "o", "ɔː": "au", "": ""]
    private static func latin(word t: String, order: Bool) -> String {
        let s = shape(t, order: order); var r = ""
        for (i, p) in s.enumerated() {
            var x = roman[p.vowel ?? ""]!
            if p.nose == "~" || (p.nose == "N" && p.onset.isEmpty && i > 0) { x = (x + "\u{303}").precomposedStringWithCanonicalMapping } else if p.nose == "N" { x += i + 1 < s.count && ["p", "b", "m"].contains(s[i + 1].onset.unicodeScalars.first.map(String.init) ?? "") ? "m" : "n" }
            if i == 2, t.hasPrefix(scalars: "तपाईं") { x = "ī" }
            r += roman[p.onset]! + x
        }
        return r
    }
    /// The line in Latin letters, the way the course writes it.
    public static func latin(_ text: String) -> String {
        let r = read(text, word: { latin(word: $0, order: $1) }, digits: { String($0) }); return r.hasSuffix(".") ? String(r.dropLast()) : r
    }

    /// A line in the voice's own signs. What isn't Nepali is left out.
    public static func say(_ text: String) -> String { read(text, word: { word($0, order: $1) }, digits: { word(numbers[$0]) }) }
    private static func read(_ text: String, word: (String, Bool) -> String, digits: (Int) -> String) -> String {
        enum Kind { case word, digit, mark }
        var t: [String] = [], kinds: [Kind] = [], isOpen = false, out = ""
        for c in text.unicodeScalars {
            let v = c.value, k: Kind? = (0x900...0x963).contains(v) || (0x970...0x97F).contains(v) || v == 0x200D || v == 0x200C ? .word : (0x966...0x96F).contains(v) ? .digit : "।?!,.…".unicodeScalars.contains(c) ? .mark : nil
            guard let k else { isOpen = false; continue }
            if isOpen, k != .mark, kinds.last == k { t[t.count - 1].unicodeScalars.append(c) } else { t.append(String(c)); kinds.append(k) }
            isOpen = true
        }
        for i in t.indices {
            switch kinds[i] {
            case .word: out += " " + word(t[i], isOrder(t, i))
            case .digit: for (n, c) in t[i].unicodeScalars.enumerated() { let d = digits(Int(c.value - 0x966)); out += (n > 0 && d.count == 1 ? "" : " ") + d }
            case .mark: if "।.…".contains(t[i]) { if !out.isEmpty { out += "." } } else { out += t[i] }
            }
        }
        return out.trimmingCharacters(in: .whitespaces)
    }
}
