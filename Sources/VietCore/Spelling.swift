/// A conservative syllable check for optional restoration at a word boundary.
/// This recognizes spelling patterns, so e.g. "tét" is valid even if the
/// user meant the English word "test". It never attempts to guess a language.
public enum VietnameseSpelling {
    private enum Tone { case level, acuteOrDot, other }

    // Swift Character equality also handles canonically decomposed input.
    private static let vowels: [Character: (base: Character, tone: Tone)] = {
        var table: [Character: (base: Character, tone: Tone)] = [:]
        for row in ["aáạàảã", "ăắặằẳẵ", "âấậầẩẫ", "eéẹèẻẽ", "êếệềểễ",
                    "iíịìỉĩ", "oóọòỏõ", "ôốộồổỗ", "ơớợờởỡ", "uúụùủũ",
                    "ưứựừửữ", "yýỵỳỷỹ"] {
            for (i, letter) in row.enumerated() {
                table[letter] = (row.first!, i == 0 ? .level : (i <= 2 ? .acuteOrDot : .other))
            }
        }
        return table
    }()

    private static let initials: Set<Substring> = [
        "", "b", "c", "ch", "d", "đ", "g", "gh", "h", "k", "kh", "l", "m",
        "n", "ng", "ngh", "nh", "p", "ph", "q", "r", "s", "t", "th", "tr", "v", "x"
    ]

    // Group by the complete rime so wrong endings such as "iêngh" and "aing"
    // fail even though their individual vowels and consonants are Vietnamese.
    private static let rimes = Set("""
        a ai ao au ay ac ach am an ang anh ap at
        ăc ăm ăn ăng ăp ăt
        âc âm ân âng âp ât âu ây
        e ec em en eng eo ep et
        ê êch êm ên ênh êp êt êu
        i ia ich im in inh ip it iu
        iêc iêm iên iêng iêp iêt iêu
        o oc oi om on ong op ot ooc oong
        oa oac oach oai oam oan oang oanh oao oap oat oay
        oăc oăm oăn oăng oăp oăt
        oe oec oem oen oeng oeo oep oet
        ô ôc ôi ôm ôn ông ôp ôt
        ơ ơi ơm ơn ơp ơt
        u ua uc ui um un ung up ut
        uâc uâm uân uâng uât uây
        uê uêch uêm uên uênh uêp uêt
        uôc uôi uôm uôn uông uôp uôt uơ
        uy uya uych uyn uynh uyp uyt uyu uyên uyêt
        ư ưa ưc ưi ưm ưn ưng ưt ưu
        ươc ươi ươm ươn ương ươp ươt ươu
        y yêm yên yêng yêp yêt yêu
        """.split(whereSeparator: { $0.isWhitespace }))

    public static func isPlausible(_ word: String) -> Bool {
        guard !word.isEmpty, word.count <= 8 else { return false }
        var base = ""
        var tone = Tone.level
        var toneIndex: Int?
        var vowelIndex: Int?
        for (index, letter) in word.lowercased().enumerated() {
            guard let vowel = vowels[letter] else {
                base.append(letter)
                continue
            }
            if vowelIndex == nil { vowelIndex = index }
            if vowel.tone != .level {
                guard toneIndex == nil else { return false }
                tone = vowel.tone
                toneIndex = index
            }
            base.append(vowel.base)
        }
        guard let split = vowelIndex else { return false }
        let onset = base.prefix(split)
        var rime = base.dropFirst(split)
        guard initials.contains(onset), let first = rime.first else { return false }

        // A syllable ending in a stop needs sắc or nặng.
        if tone != .acuteOrDot && ["c", "ch", "p", "t"].contains(where: base.hasSuffix) {
            return false
        }

        // Distinguish consonantal u/i in "quả", "già" from the vowel in
        // "gì", "gìn", "giếng". Other rimes allow both common tone positions.
        switch onset {
        case "q":
            guard first == "u", toneIndex != split, let next = rime.dropFirst().first,
                  "aăâeêioôơy".contains(next) else { return false }
            if next != "y" { rime = rime.dropFirst() }
        case "g" where first == "i":
            if let next = rime.dropFirst().first, vowels[next] != nil, !rime.hasPrefix("iê") {
                guard toneIndex != split else { return false }
                rime = rime.dropFirst()
            }
        case "c", "g", "ng":
            guard !"eêiy".contains(first) else { return false }
        case "gh", "ngh":
            guard "eêi".contains(first) else { return false }
        case "k":
            guard "eêiy".contains(first) else { return false }
        default:
            break
        }
        return rimes.contains(rime)
    }
}
