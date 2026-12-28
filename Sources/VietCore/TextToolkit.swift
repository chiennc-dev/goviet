import Foundation

public enum TextEncoding: String, CaseIterable, Codable, Sendable {
    case unicode, decomposed, tcvn3, vniWindows
}

/// Converts plain text as it appears when legacy font bytes are displayed
/// as Windows-1252. It never accesses the pasteboard or document files.
public enum TextToolkit {
    public static func convert(
        _ text: String,
        from: TextEncoding,
        to: TextEncoding,
        stripMarks: Bool = false
    ) -> String {
        var decoded: String
        switch from {
        case .unicode, .decomposed:
            decoded = text
        case .tcvn3:
            decoded = substitute(text, using: tables.fromABC)
        case .vniWindows:
            decoded = decodeVNI(text)
        }
        if stripMarks {
            decoded = substitute(decoded, using: tables.plain)
        }
        switch to {
        case .unicode: return decoded.precomposedStringWithCanonicalMapping
        case .decomposed: return decoded.decomposedStringWithCanonicalMapping
        case .tcvn3: return substitute(decoded, using: tables.toABC)
        case .vniWindows: return substitute(decoded, using: tables.toVNI)
        }
    }

    // Swift's Character equality also recognises decomposed Vietnamese letters.
    private static func substitute(_ text: String, using map: [Character: String]) -> String {
        var result = ""
        result.reserveCapacity(text.utf8.count)
        for letter in text {
            if let replacement = map[letter] {
                result += replacement
            } else {
                result.append(letter)
            }
        }
        return result
    }

    // Consume pairs first: for example ôø is ờ, while ô alone is ơ.
    private static func decodeVNI(_ text: String) -> String {
        var result = ""
        result.reserveCapacity(text.utf8.count)
        var index = text.startIndex
        while index < text.endIndex {
            let first = text[index]
            text.formIndex(after: &index)
            if index < text.endIndex, let vowel = tables.vniPairs[first]?[text[index]] {
                result.append(vowel)
                text.formIndex(after: &index)
            } else {
                result.append(tables.vniSingles[first] ?? first)
            }
        }
        return result
    }

    private static let tables = Tables()

    private struct Tables {
        var plain: [Character: String] = [:]
        var fromABC: [Character: String] = [:]
        var toABC: [Character: String] = [:]
        var toVNI: [Character: String] = [:]
        var vniSingles: [Character: Character] = [:]
        var vniPairs: [Character: [Character: Character]] = [:]

        init() {
            // Display characters for TCVN 5712-3 (ABC) and VNI ANSI (Windows).
            // The first column is the unmarked letter. The others run in
            // parallel, with tones in the order huyền, hỏi, ngã, sắc, nặng.
            let rows = [
                ("a", "àảãáạ",  "µ¶·¸¹", "aø aû aõ aù aï"),
                ("a", "ăằẳẵắặ", "¨»¼½¾Æ", "aê aè aú aü aé aë"),
                ("a", "âầẩẫấậ", "©ÇÈÉÊË", "aâ aà aå aã aá aä"),
                ("d", "đ",      "®",      "ñ"),
                ("e", "èẻẽéẹ",  "ÌÎÏÐÑ",  "eø eû eõ eù eï"),
                ("e", "êềểễếệ", "ªÒÓÔÕÖ", "eâ eà eå eã eá eä"),
                ("i", "ìỉĩíị",  "×ØÜÝÞ",  "ì æ ó í ò"),
                ("o", "òỏõóọ",  "ßáâãä",  "oø oû oõ où oï"),
                ("o", "ôồổỗốộ", "«åæçèé", "oâ oà oå oã oá oä"),
                ("o", "ơờởỡớợ", "¬êëìíî", "ô ôø ôû ôõ ôù ôï"),
                ("u", "ùủũúụ",  "ïñòóô",  "uø uû uõ uù uï"),
                ("u", "ưừửữứự", "\u{ad}õö÷øù", "ö öø öû öõ öù öï"),
                ("y", "ỳỷỹýỵ",  "úûüýþ",  "yø yû yõ yù î")
            ]
            // TCVN3 uses a separate font for capital vowels with tones.
            // Without font information these 60 symbols decode as lowercase.
            let capitals = Dictionary(uniqueKeysWithValues: zip("ĂÂĐÊÔƠƯ", "¡¢§£¤¥¦"))
            for (base, letters, abc, vni) in rows {
                for ((lower, code), token) in zip(zip(letters, abc), vni.split(separator: " ")) {
                    let upper = Character(lower.uppercased())
                    plain[lower] = base
                    plain[upper] = base.uppercased()
                    toABC[lower] = String(code)
                    fromABC[code] = String(lower)
                    toABC[upper] = String(capitals[upper] ?? code)
                    if let capital = capitals[upper] {
                        fromABC[capital] = String(upper)
                    }
                    addVNI(lower, token: String(token))
                    addVNI(upper, token: token.uppercased())
                }
            }
        }

        private mutating func addVNI(_ letter: Character, token: String) {
            toVNI[letter] = token
            let first = token[token.startIndex]
            if token.count == 1 {
                vniSingles[first] = letter
            } else if let mark = token.last {
                vniPairs[first, default: [:]][mark] = letter
            }
        }
    }
}
