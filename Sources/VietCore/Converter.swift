/// A pure, replayable conversion of the keystrokes of one word. Only ordinary
/// Unicode text leaves this module. The host decides when to commit a word.
public enum VietnameseConverter {
    public static func convert(_ raw: String, options: TypingOptions = TypingOptions()) -> String {
        var word = Word(options: options)
        word.letters.reserveCapacity(raw.utf8.count)
        for key in raw { word.type(key) }
        return word.finish()
    }
}

private enum Alphabet {
    // Columns are unmarked, sắc, huyền, hỏi, ngã, nặng. The same indices
    // describe VNI keys 0...5 and the two other input methods below.
    static let rows: [Character: [Character]] = [
        "a": Array("aáàảãạ"), "ă": Array("ăắằẳẵặ"), "â": Array("âấầẩẫậ"),
        "e": Array("eéèẻẽẹ"), "ê": Array("êếềểễệ"), "i": Array("iíìỉĩị"),
        "o": Array("oóòỏõọ"), "ô": Array("ôốồổỗộ"), "ơ": Array("ơớờởỡợ"),
        "u": Array("uúùủũụ"), "ư": Array("ưứừửữự"), "y": Array("yýỳỷỹỵ")
    ]
    static let decoded: [Character: (Character, Int)] = {
        var result: [Character: (Character, Int)] = [:]
        for (base, row) in rows {
            for (tone, vowel) in row.enumerated() { result[vowel] = (base, tone) }
        }
        return result
    }()
    static let telex: [Character: Int] = ["z": 0, "s": 1, "f": 2, "r": 3, "x": 4, "j": 5]
    static let viqr: [Character: Int] = ["0": 0, "'": 1, "`": 2, "?": 3, "~": 4, ".": 5]
    static let hats: [Character: Character] = ["a": "â", "e": "ê", "o": "ô"]
    static let shortcuts: [Character: Character] = ["[": "ơ", "]": "ư", "{": "Ơ", "}": "Ư"]
}

private struct Letter {
    var base: Character
    var tone: Int
    var uppercase: Bool
    var shortcut: Character?

    init(_ key: Character, shortcut: Character? = nil) {
        let lower = key.lowercased().first ?? key
        (base, tone) = Alphabet.decoded[lower] ?? (lower, 0)
        uppercase = key.isUppercase
        self.shortcut = shortcut
    }

    var isVowel: Bool { Alphabet.rows[base] != nil }
    var plain: Character {
        switch base {
        case "ă", "â": return "a"
        case "ê": return "e"
        case "ô", "ơ": return "o"
        case "ư": return "u"
        case "đ": return "d"
        default: return base
        }
    }

    func rendered(tone: Int) -> Character {
        let value = Alphabet.rows[base]?[tone] ?? base
        return uppercase ? (value.uppercased().first ?? value) : value
    }
}

private struct Word {
    let options: TypingOptions
    var letters: [Letter] = []
    var escaped = false
    // A single mark can shape both letters of ươ. Accept a second explicit
    // mark as well, as in duong9772 or duongwwfd.
    var canRepeatPairMark = false

    mutating func type(_ key: Character) {
        let next = Letter(key)
        let lower = next.base
        let pairMark = canRepeatPairMark
        canRepeatPairMark = false
        if options.method == .viqr {
            if escaped {
                escaped = false
                if !"^+(.`'~?\\0dD".contains(key) { append(Letter("\\")) }
                append(next)
                return
            }
            if key == "\\" {
                escaped = true
                return
            }
        }

        if let shortcut = letters.last?.shortcut, shortcut.lowercased() == key.lowercased() {
            letters[letters.count - 1] = Letter(shortcut)
            return
        }

        let vowels = trailingVowels()
        let nucleus = soundVowels(vowels)
        let tone: Int?
        switch options.method {
        case .telex, .simpleTelex: tone = Alphabet.telex[lower]
        case .vni: tone = key.isASCII && key.isNumber ? key.wholeNumberValue : nil
        case .viqr: tone = Alphabet.viqr[key]
        }
        if let tone, tone <= 5, !vowels.isEmpty {
            let previous = vowels.first { letters[$0].tone != 0 }
            if tone != 0 || previous != nil {
                let oldTone = previous.map { letters[$0].tone } ?? 0
                if let previous { letters[previous].tone = 0 }
                if oldTone == tone {
                    append(next)
                } else {
                    letters[nucleus.lowerBound].tone = tone
                }
                return
            }
        }

        if lower == (options.method == .vni ? "9" : "d"),
           letters.first?.plain == "d",
           letters.count == 1 || (options.freeMarking && vowels.lowerBound == 1 && !vowels.isEmpty) {
            shape(0, as: "đ", with: next)
            return
        }

        if options.method == .telex, let shortcut = Alphabet.shortcuts[key] {
            append(Letter(shortcut, shortcut: key))
            return
        }

        if !nucleus.isEmpty && (options.freeMarking || nucleus.upperBound == letters.count) {
            let candidates = options.freeMarking ? nucleus : (nucleus.upperBound - 1)..<nucleus.upperBound
            switch options.method {
            case .telex, .simpleTelex:
                // The second o in ngoáo / khoèo is itself a vowel. Searching
                // backward for a free circumflex would corrupt these rimes.
                let glide = lower == "o" && nucleus.count == 2 && nucleus.upperBound == letters.count
                    && letters[nucleus.lowerBound].base == "o" && "ae".contains(letters[nucleus.lowerBound + 1].base)
                if !glide, let hat = Alphabet.hats[lower],
                   let i = candidates.last(where: { letters[$0].plain == lower }) {
                    shape(i, as: hat, with: next)
                    return
                }
                if lower == "w", hook(nucleus, key: next, allowBreve: true, repeatPair: pairMark) { return }
            case .viqr, .vni:
                let vni = options.method == .vni
                if key == (vni ? "6" : "^"),
                   let i = candidates.last(where: { Alphabet.hats[letters[$0].plain] != nil }),
                   let hat = Alphabet.hats[letters[i].plain] {
                    shape(i, as: hat, with: next)
                    return
                }
                if key == (vni ? "8" : "("), let i = candidates.last(where: { letters[$0].plain == "a" }) {
                    shape(i, as: "ă", with: next)
                    return
                }
                if key == (vni ? "7" : "+"), hook(nucleus, key: next, allowBreve: false, repeatPair: pairMark) {
                    return
                }
            }
        }

        if options.method == .telex, lower == "w", acceptsStandaloneW {
            append(Letter(next.uppercase ? "Ư" : "ư", shortcut: key))
        } else {
            append(next)
        }
    }

    var acceptsStandaloneW: Bool {
        if letters.count == 2 && letters[0].base == "g" && letters[1].base == "i" { return true }
        return !letters.contains { $0.isVowel || $0.base == "w" }
    }

    mutating func append(_ next: Letter) {
        // A following consonant or glide disambiguates ưo and uơ as ươ.
        let n = letters.count
        if n >= 2, letters[n - 2].plain == "u", letters[n - 1].plain == "o",
           letters[n - 2].base == "ư" || letters[n - 1].base == "ơ",
           !(n == 3 && letters[0].base == "q"), "icmnptu".contains(next.base) {
            letters[n - 2].base = "ư"
            letters[n - 1].base = "ơ"
        }
        letters.append(next)
    }

    mutating func shape(_ i: Int, as target: Character, with key: Letter) {
        if letters[i].base == target {
            letters[i].base = letters[i].plain
            append(key)
        } else {
            letters[i].base = target
        }
    }

    mutating func hook(_ vowels: Range<Int>, key: Letter, allowBreve: Bool, repeatPair: Bool) -> Bool {
        let start = vowels.lowerBound
        if vowels.count >= 2, letters[start].plain == "u" {
            let next = start + 1
            switch letters[next].plain {
            case "o" where options.freeMarking || next == letters.count - 1:
                let firstMarked = letters[start].base == "ư"
                let bothMarked = firstMarked && letters[next].base == "ơ"
                if bothMarked {
                    if !repeatPair {
                        letters[start].base = "u"
                        letters[next].base = "o"
                        append(key)
                    }
                } else {
                    // Open huơ / thuở keep the first u plain. An explicit
                    // second horn, a final consonant or a glide makes ươ.
                    let hOrTh = (start == 1 || (start == 2 && letters[0].base == "t"))
                        && letters[start - 1].base == "h"
                    let open = next == letters.count - 1 && hOrTh
                    if !open || firstMarked || letters[next].base == "ơ" {
                        letters[start].base = "ư"
                    }
                    letters[next].base = "ơ"
                    canRepeatPairMark = !firstMarked && !open
                }
                return true
            case "a", "u":
                guard options.freeMarking else { return false }
                shape(start, as: "ư", with: key)
                return true
            default: break
            }
        }
        let targets = allowBreve ? "aou" : "ou"
        guard let i = vowels.last(where: { targets.contains(letters[$0].plain) }),
              options.freeMarking || i == letters.count - 1 else { return false }
        switch letters[i].plain {
        case "a": shape(i, as: "ă", with: key)
        case "o": shape(i, as: "ơ", with: key)
        default: shape(i, as: "ư", with: key)
        }
        return true
    }

    /// Only a Vietnamese coda may intervene between the vowel and a mark.
    /// In particular, a literal modifier from a double tap ends the cluster.
    func trailingVowels() -> Range<Int> {
        var end = letters.count
        if end > 0, !letters[end - 1].isVowel {
            switch letters[end - 1].base {
            case "c", "m", "n", "p", "t", "k": end -= 1
            case "g" where end >= 2 && letters[end - 2].base == "n": end -= 2
            case "h" where end >= 2 && "cn".contains(letters[end - 2].base): end -= 2
            default: return end..<end
            }
        }
        var start = end
        while start > 0, letters[start - 1].isVowel { start -= 1 }
        return start..<end
    }

    func soundVowels(_ range: Range<Int>) -> Range<Int> {
        guard range.lowerBound == 1, range.count >= 2 else { return range }
        if (letters[0].base == "q" && letters[1].base == "u")
            || (letters[0].base == "g" && letters[1].base == "i") {
            return 2..<range.upperBound
        }
        return range
    }

    func tonePosition(in vowels: Range<Int>) -> Int {
        let first = vowels.lowerBound
        let last = vowels.upperBound - 1
        if first == last { return first }
        if let shaped = vowels.last(where: { "ăâêôơ".contains(letters[$0].base) }) { return shaped }
        if vowels.count >= 3 { return first + 1 }
        if last < letters.count - 1 && letters[last + 1].base.isLetter { return last }
        if options.modernTone {
            switch (letters[first].base, letters[last].base) {
            case ("o", "a"), ("o", "e"), ("u", "y"): return last
            default: break
            }
        }
        return first
    }

    /// Resolve the tone after all shape changes, so typing the tone early
    /// and typing it at the end give the same result, even for gi- and qu-.
    mutating func finish() -> String {
        var result = ""
        var i = 0
        while i < letters.count {
            if !letters[i].isVowel {
                result.append(letters[i].rendered(tone: 0))
                i += 1
                continue
            }
            let first = i
            var tone = 0
            while i < letters.count && letters[i].isVowel {
                if letters[i].tone != 0 { tone = letters[i].tone }
                i += 1
            }
            let nucleus = soundVowels(first..<i)
            // In "uwos" and "u7o1" the horn on ư also shapes o before a
            // coda arrives. Resolve this only after replay so an explicit
            // second mark in "uwows" still adds a horn instead of undoing it.
            // Open uơ (thuở, huơ), qu- and explicit VIQR are left alone.
            if options.method != .viqr, nucleus.count == 2,
               letters[i - 2].base == "ư", letters[i - 1].base == "o",
               !(i == 3 && letters[0].base == "q") {
                letters[i - 1].base = "ơ"
            }
            let target = tonePosition(in: nucleus)
            for index in first..<i {
                result.append(letters[index].rendered(tone: target == index ? tone : 0))
            }
        }
        if escaped { result.append("\\") }
        return result
    }
}
