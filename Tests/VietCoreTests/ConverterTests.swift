import XCTest
@testable import VietCore

final class ConverterTests: XCTestCase {
    private func check(
        _ examples: [String: String], _ method: TypingMethod = .telex,
        modern: Bool = false, free: Bool = true,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let options = TypingOptions(method: method, modernTone: modern, freeMarking: free)
        for (keys, result) in examples {
            XCTAssertEqual(VietnameseConverter.convert(keys, options: options), result,
                           "\(method) \(keys)", file: file, line: line)
        }
    }

    func testTelex() {
        check(["": "", "Tieengs": "Tiếng", "Vieetj": "Việt", "CHAOF": "CHÀO", "Ddaays": "Đấy",
               "NGuyeexn": "NGuyễn", "dduwowngf": "đường", "dduowngf": "đường",
               "dduwongf": "đường", "duongwwfd": "đường", "duongwfd": "đường",
               "toois": "tối", "vaayj": "vậy", "Haf": "Hà", "Nooij": "Nội", "go4": "go4"])
    }

    func testTonesInOpenAndClosedSyllables() {
        check(["hoaf": "hòa", "khoer": "khỏe", "thuys": "thúy", "hoanf": "hoàn",
               "thuynhf": "thuỳnh", "xoafs": "xóa", "hoair": "hoải", "khuya": "khuya",
               "ngoaos": "ngoáo", "khoeof": "khoèo", "ngoaif": "ngoài", "tieeur": "tiểu",
               "nguowif": "người", "nguoifw": "người", "muwas": "mứa", "muaw": "mưa", "cuuws": "cứu",
               "cuwus": "cứu", "thuowr": "thuở", "huowu": "hươu", "huowngs": "hướng",
               "muoons": "muốn", "laaur": "lẩu", "rauf": "ràu"])
        check(["hoaf": "hoà", "khoer": "khoẻ", "thuys": "thuý", "hoanf": "hoàn",
               "luas": "lúa", "cuar": "của", "dduaf": "đùa", "biaj": "bịa"], modern: true)
    }

    func testQuAndGiOnsets() {
        check(["gif": "gì", "ginf": "gìn", "giaf": "già", "giair": "giải", "giowf": "giờ",
               "gias": "giá", "gioir": "giỏi", "giuwax": "giữa", "gieengs": "giếng",
               "giaso": "giáo", "quas": "quá", "quar": "quả", "quys": "quý",
               "quowr": "quở", "quoocs": "quốc", "quaays": "quấy", "quyeets": "quyết",
               "quawng": "quăng", "quyeenf": "quyền", "quyenef": "quyền"])
    }

    func testRepeatedMarkersAndToneReplacement() {
        check(["ass": "as", "guitarr": "guitar", "WWindowws": "Windows", "ddd": "dd",
               "aaas": "áa", "ooo": "oo", "aww": "aw", "oww": "ow", "uww": "uw",
               "toanfs": "toán", "toansz": "toan", "tieengsz": "tiêng", "z": "z", "ww": "w", "www": "ww"])
        check(["e11": "e1", "a66": "a6", "d99": "d9", "toan21": "toán", "toan10": "toan"], .vni)
    }

    func testShortcutsAndSimplifiedTelex() {
        check(["w": "ư", "W": "Ư", "twf": "từ", "[": "ơ", "]": "ư", "{": "Ơ", "}": "Ư",
               "][ng": "ương", "dd][ngf": "đường", "uow": "ươ", "giwx": "giữ",
               "[[": "[", "]]": "]", "}}": "}"])
        check(["w": "w", "W": "W", "tw": "tw", "[]": "[]", "}{": "}{",
               "twf": "twf", "tuwf": "từ", "aw": "ă", "dduowngf": "đường"], .simpleTelex)
    }

    func testMarkingBeforeAndAfterCoda() {
        check(["tiengse": "tiếng", "quocso": "quốc", "duongwdf": "đường",
               "thangw": "thăng", "thangaw": "thăng", "toasn": "toán"])
        check(["tiengse": "tiénge", "tieengs": "tiếng",
               "duongw": "duongw", "dduwowngf": "đường", "toans": "toán", "datd": "datd"], free: false)
    }

    func testVNI() {
        check(["Tie6ng1": "Tiếng", "Vie6t5": "Việt", "d9u7o7ng2": "đường",
               "duong9772": "đường", "duong972": "đường", "NGUYE64N": "NGUYỄN",
               "tua6n2": "tuần", "hoang18": "hoắng", "To6i": "Tôi", "nguoi72": "người",
               "truong72": "trường", "1234567890": "1234567890", "DD": "DD"], .vni)
    }

    func testVIQR() {
        check(["Tie^'ng": "Tiếng", "Vie^.t": "Việt", "ddu+o+ng`": "đường",
               "duongd++`": "đường", "ma?": "mả", "ma~": "mã", "ma.": "mạ",
               "ma('t": "mắt", "ma'0": "ma", "tan\\?": "tan?", "xin\\.": "xin.",
               "tan\\": "tan\\", "a\\\\": "a\\", "d\\d": "dd"], .viqr)
    }

    func testAllVietnameseVowelsAndTones() {
        let table = [
            ("a", "a", "a", "aáàảãạ"), ("aw", "a8", "a(", "ăắằẳẵặ"),
            ("aa", "a6", "a^", "âấầẩẫậ"), ("e", "e", "e", "eéèẻẽẹ"),
            ("ee", "e6", "e^", "êếềểễệ"), ("i", "i", "i", "iíìỉĩị"),
            ("o", "o", "o", "oóòỏõọ"), ("oo", "o6", "o^", "ôốồổỗộ"),
            ("ow", "o7", "o+", "ơớờởỡợ"), ("u", "u", "u", "uúùủũụ"),
            ("uw", "u7", "u+", "ưứừửữự"), ("y", "y", "y", "yýỳỷỹỵ")
        ]
        for (telex, vni, viqr, row) in table {
            for (i, vowel) in row.enumerated() {
                let entries: [(TypingMethod, String, String)] = [
                    (.telex, telex, " sfrxj"), (.simpleTelex, telex, " sfrxj"),
                    (.vni, vni, " 12345"), (.viqr, viqr, " '`?~.")
                ]
                for (method, stem, marks) in entries {
                    let input = stem + (i == 0 ? "" : String(Array(marks)[i]))
                    check([input: String(vowel), input.uppercased(): vowel.uppercased()], method)
                }
            }
        }
    }

    func testReentryFromUnicodeAfterBackspace() {
        check(["Việtt": "Việtt", "Việts": "Viết", "giờs": "giớ", "đươnf": "đườn",
               "o\u{031B}\u{0301}f": "ờ", "u\u{031B}a": "ưa"])
    }
}
