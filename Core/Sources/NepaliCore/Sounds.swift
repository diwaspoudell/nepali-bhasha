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

    /// The word's pieces, without the vowels that nobody says.
    private static func shape(_ text: String) -> [Piece] {
        var w = text.precomposedStringWithCanonicalMapping.unicodeScalars.filter { $0 != "\u{200D}" && $0 != "\u{200C}" }.map { $0 }
        let start = Array("क्ष".unicodeScalars); func swap(_ a: String, _ b: String) { let x = Array(a.unicodeScalars), y = Array(b.unicodeScalars); var i = 0; while i + x.count <= w.count { if Array(w[i..<i + x.count]) == x { w.replaceSubrange(i..<i + x.count, with: y); i += y.count } else { i += 1 } } }
        swap("ज्ञ", "ग्य"); swap("क्ष", w.starts(with: start) ? "छ्य" : "क्छ")
        var s = pieces(w); let n = s.count; if n == 0 { return s }
        var plain = String.UnicodeScalarView(); plain.append(contentsOf: w); let spelt = String(plain)
        let end = w.last!, isVerb = (end == "न" || end == "छ") && ["न्छ", "र्छ", "ल्छ", "क्छ", "ग्छ", "स्छ", "छ", "\u{94D}न", "दैन", "एन", "\u{947}न", "इन", "\u{93F}न", "\u{948}न", "\u{94C}न"].contains { spelt.hasSuffix(scalars: $0) }
        let isCluster = n > 1 && s[n - 2].vowel == nil, stays = keep.contains(spelt) || spelt.hasSuffix(scalars: "बाट") || spelt.hasSuffix(scalars: "सँग")
        if s[n - 1].vowel == "ə", s[n - 1].nose == nil, n > 1, !isCluster, s[n - 1].onset != "j", s[n - 1].onset != "h", !stays, !isVerb { s[n - 1].vowel = nil }
        // Before an ending the vowel in between goes: नेपालमा is said nepālmā.
        if n > 2, s[n - 2].vowel == "ə", s[n - 2].nose == nil, !s[n - 2].onset.isEmpty, s[n - 3].vowel != nil, s[n - 1].vowel != nil, !s[n - 1].onset.isEmpty, ["मा", "को", "ले", "का", "की"].contains(where: { spelt.hasSuffix(scalars: $0) }) { s[n - 2].vowel = nil }
        return s
    }
    private static let keep = Set(TalkRules.shared.file.keep)

    static func word(_ text: String) -> String {
        let s = shape(text), n = s.count
        let v = s.indices.filter { s[$0].vowel != nil }; if v.isEmpty { return s.map(\.onset).joined() }
        func isHeavy(_ i: Int) -> Bool { s[i].vowel!.unicodeScalars.count > 1 || s[i].nose != nil || (i + 1 < n && s[i + 1].vowel == nil) }
        let main = isHeavy(v[0]) || v.count < 2 || !isHeavy(v[1]) || (v[1] == v.last! && !s[v[1]].vowel!.unicodeScalars.contains("ː")) ? v[0] : v[1]
        var r = ""
        for (i, p) in s.enumerated() {
            var x = p.vowel ?? ""; if i == main, x == "ə" { x = "ʌ" }
            let next = i + 1 < n ? s[i + 1].onset.unicodeScalars.first : nil, isThin = p.nose == "~" || (p.nose == "N" && p.onset.isEmpty && !x.isEmpty && i > 0)
            if p.nose == "N", !isThin { x += next.map { "pbm".unicodeScalars.contains($0) } == true ? "m" : next.map { "kɡshjɾlw".unicodeScalars.contains($0) } == true ? "ŋ" : "n" } else if isThin, let f = x.unicodeScalars.first { var u = String.UnicodeScalarView(); u.append(f); u.append("\u{303}"); u.append(contentsOf: x.unicodeScalars.dropFirst()); x = String(u) }
            r += p.onset + (i == main ? "ˈ" : "") + x
        }
        return r
    }

    private static let roman: [String: String] = ["k": "k", "kʰ": "kh", "ɡ": "g", "ɡʰ": "gh", "ŋ": "ng", "c": "ch", "cʰ": "chh", "ɟ": "j", "ɟʰ": "jh", "ʈ": "ṭ", "ʈʰ": "ṭh", "ɖ": "ḍ", "ɖʰ": "ḍh", "t": "t", "tʰ": "th", "d": "d", "dʰ": "dh", "n": "n", "p": "p", "pʰ": "ph", "b": "b", "bʰ": "bh", "m": "m", "j": "y", "ɾ": "r", "l": "l", "w": "w", "s": "s", "h": "h",
        "ə": "a", "aː": "ā", "ɪ": "i", "iː": "ī", "ʊ": "u", "uː": "ū", "ɾɪ": "ri", "eː": "e", "ɛː": "ai", "oː": "o", "ɔː": "au", "": ""]
    private static func latin(word t: String) -> String {
        let s = shape(t); var r = ""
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
        let r = read(text, word: latin(word:), digits: { String($0) }); return r.hasSuffix(".") ? String(r.dropLast()) : r
    }

    /// A line in the voice's own signs. What isn't Nepali is left out.
    public static func say(_ text: String) -> String { read(text, word: word, digits: { word(numbers[$0]) }) }
    private static func read(_ text: String, word: (String) -> String, digits: (Int) -> String) -> String {
        var out = "", now = String.UnicodeScalarView(), wasDigit = false
        func flush() { if !now.isEmpty { out += " " + word(String(now)); now = .init() } }
        for c in text.unicodeScalars {
            let v = c.value
            if (0x900...0x963).contains(v) || (0x970...0x97F).contains(v) || v == 0x200D || v == 0x200C { now.append(c); wasDigit = false; continue }
            flush()
            if (0x966...0x96F).contains(v) { let d = digits(Int(v - 0x966)); out += (wasDigit && d.count == 1 ? "" : " ") + d; wasDigit = true; continue }
            wasDigit = false
            if "।.…".unicodeScalars.contains(c) { if !out.isEmpty { out += "." } } else if "?!,".unicodeScalars.contains(c) { out.unicodeScalars.append(c) }
        }
        flush(); return out.trimmingCharacters(in: .whitespaces)
    }
}
