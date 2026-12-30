import Foundation

/// The teacher nobody sees. After each line of the learner it may give the person one hint for the answer. It's a rule, not a model: a model that was asked for hints made them up for their own sake.
/// tools/talk/teacher.py is the same in Python, with how often it's right.
extension TalkRules {
    private static let nobody: Set<String> = ["र", "अनि", "पनि"]
    private static let subjects: [String: Tags] = {
        var o: [String: Tags] = [:]; for w in ["म", "मैले"] { o[plain(w)] = .i }; for w in ["तिमी", "तिमीले"] { o[plain(w)] = .timi }; for w in ["तपाईं", "तपाईंले", "तपाई", "तपाइँ"] { o[plain(w)] = .tapai }; return o
    }()
    private static func splitWords(_ s: Substring) -> [String] {
        s.unicodeScalars.split { u in !((0x900...0x963).contains(u.value) || (0x970...0x97F).contains(u.value) || u == "\u{200D}" || u == "\u{200C}" || u == "'" || u == "’") }.map { String(String.UnicodeScalarView($0)) }
    }
    private static func ends(_ w: String, _ with: [String]) -> Bool { let u = Array(w.unicodeScalars); return with.contains { e in let k = Array(e.unicodeScalars); return u.count >= k.count && u.suffix(k.count).elementsEqual(k) } }
    private static func isDone(_ w: String) -> Bool { ends(w, ["को", "का", "की", "दै"]) }

    /// The verb doesn't go with म, तिमी or तपाईं, or it speaks of now although the line says yesterday.
    func hasSlip(_ line: String) -> Bool {
        let all = Self.plain(line); if slip.firstMatch(in: all, range: NSRange(all.startIndex..., in: all)) != nil { return true } // मैले गएँ, मको, दुईवटा छोरी
        let we = Self.plain("हामी"), yesterday = Self.plain("हिजो"), others = Set(["आज", "भोलि", "अहिले"].map(Self.plain))
        for part in line.replacingOccurrences(of: "..", with: "।").split(whereSeparator: { "।?!,…".contains($0) }) {
            let w = Self.splitWords(part), p = w.map(Self.plain), at = w.indices.filter { Self.subjects[p[$0]] != nil }
            for (n, i) in at.enumerated() {
                let rest = Array(w[(i + 1)..<(n + 1 < at.count ? at[n + 1] : w.count)])
                if let f = rest.first, Self.nobody.contains(f) { continue }
                if rest.contains(where: { Self.ends($0, ["ले"]) }) { continue } // somebody else comes in
                let found = rest.filter { $0 != "किन" }.map { tags(Self.plain($0)) }.filter { !$0.isEmpty }
                if found.isEmpty || found.contains(where: { $0.contains(.nobody) }) { continue } // no verb we know, or a form that goes with anybody
                var may = Self.subjects[p[i]]!; if may == .i, p.contains(we) { may.insert(.we) }
                if !found.contains(where: { !$0.isDisjoint(with: may) }) { return true }
            }
            if p.contains(yesterday), !p.contains(where: others.contains), let last = w.last, Self.ends(last, ["छु", "छौ", "न्छ", "न्छन्", "छौं", "छौँ"]), !w.dropLast().contains(where: Self.isDone), !tags(Self.plain(last)).isEmpty,
               !Self.isDone(String(String.UnicodeScalarView(last.unicodeScalars.dropLast(2)))) { return true }
        }
        return false
    }
    /// The hint for the answer to the last line in this talk, or nothing. A slip gives none: how it's said right comes from the checked lines, not from a model.
    func hint(_ talk: [TalkTurn]) -> String {
        let mine = talk.filter { $0.isLearner && $0.text != file.enter }.map(\.text), theirs = talk.filter { !$0.isLearner }.map(\.text); guard let l = mine.last else { return "" }
        if mine.suffix(3).filter(isLost).count > 1 { return file.aims["lost"] ?? "" }
        if isLost(l) { return "" } // that has a rule of its own
        if mine.count > 2, mine.suffix(3).allSatisfy({ Self.splitWords($0[...]).count < 3 }) { return file.aims["short"] ?? "" }
        return theirs.count > 1 && theirs.suffix(2).allSatisfy { $0.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("?") } ? file.aims["asks"] ?? "" : ""
    }
}
