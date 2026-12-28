import XCTest
@testable import VietCore

final class TextToolkitTests: XCTestCase {
    private let lower = "àảãáạăằẳẵắặâầẩẫấậđèẻẽéẹêềểễếệìỉĩíịòỏõóọôồổỗốộơờởỡớợùủũúụưừửữứựỳỷỹýỵ"
    private let phrase = "Tiếng Việt\tĐường phố!\r\n"
    private let abc = "TiÕng ViÖt\t§\u{ad}êng phè!\r\n"
    private let vni = "Tieáng Vieät\tÑöôøng phoá!\r\n"

    func testPlainTextBetweenLegacyTables() {
        XCTAssertEqual(TextToolkit.convert(phrase, from: .unicode, to: .tcvn3), abc)
        XCTAssertEqual(TextToolkit.convert(abc, from: .tcvn3, to: .unicode), phrase)
        XCTAssertEqual(TextToolkit.convert(phrase, from: .unicode, to: .vniWindows), vni)
        XCTAssertEqual(TextToolkit.convert(vni, from: .vniWindows, to: .unicode), phrase)
        XCTAssertEqual(TextToolkit.convert(abc, from: .tcvn3, to: .vniWindows), vni)
        XCTAssertEqual(TextToolkit.convert(vni, from: .vniWindows, to: .tcvn3), abc)
    }

    func testUnicodeNormalizationByScalarValue() {
        let nfd = TextToolkit.convert("ếệ", from: .unicode, to: .decomposed)
        XCTAssertEqual(Array(nfd.utf16), [0x65, 0x302, 0x301, 0x65, 0x323, 0x302])
        let nfc = TextToolkit.convert(nfd, from: .decomposed, to: .unicode)
        XCTAssertEqual(Array(nfc.utf16), [0x1EBF, 0x1EC7])
        XCTAssertEqual(TextToolkit.convert(nfd, from: .decomposed, to: .vniWindows), "eáeä")
        XCTAssertEqual(TextToolkit.convert(nfd, from: .decomposed, to: .tcvn3), "ÕÖ")
    }

    func testVNIVowelsAndCases() {
        let words = "TIẾNG VIỆT, Mỹ, kỳ, tỷ, ý, tỵ, chỉ, nghĩ, trị, ơ"
        let expected = "TIEÁNG VIEÄT, Myõ, kyø, tyû, yù, tî, chæ, nghó, trò, ô"
        XCTAssertEqual(TextToolkit.convert(words, from: .unicode, to: .vniWindows), expected)
        XCTAssertEqual(TextToolkit.convert(expected, from: .vniWindows, to: .unicode), words)
        let both = lower + lower.uppercased()
        XCTAssertEqual(both.count, 134)
        let encoded = TextToolkit.convert(both, from: .unicode, to: .vniWindows)
        XCTAssertTrue(encoded.unicodeScalars.allSatisfy { $0.value < 256 })
        XCTAssertEqual(TextToolkit.convert(encoded, from: .vniWindows, to: .unicode), both)
    }

    func testTCVN3RoundTripAndCaseLimitation() {
        let representable = lower + "ĂÂĐÊÔƠƯ"
        let encoded = TextToolkit.convert(representable, from: .unicode, to: .tcvn3)
        XCTAssertTrue(encoded.unicodeScalars.allSatisfy { $0.value < 256 })
        XCTAssertEqual(TextToolkit.convert(encoded, from: .tcvn3, to: .unicode), representable)
        XCTAssertEqual(TextToolkit.convert("ĂÂĐÊÔƠƯ ÁẾ", from: .unicode, to: .tcvn3), "¡¢§£¤¥¦ ¸Õ")
        XCTAssertEqual(TextToolkit.convert("¡¢§£¤¥¦ ¸Õ", from: .tcvn3, to: .unicode), "ĂÂĐÊÔƠƯ áế")
    }

    func testStrippingIsVietnameseSpecific() {
        let text = "Đắk Lắk, đường, Ỹ, Ậ, ừ — 中, ü, ñ, 👩🏽‍💻"
        let source = text.decomposedStringWithCanonicalMapping
        XCTAssertEqual(TextToolkit.convert(source, from: .decomposed, to: .unicode, stripMarks: true),
                       "Dak Lak, duong, Y, A, u — 中, ü, ñ, 👩🏽‍💻")
        XCTAssertEqual(TextToolkit.convert(abc, from: .tcvn3, to: .vniWindows, stripMarks: true),
                       "Tieng Viet\tDuong pho!\r\n")
    }

    func testPlainASCIIAndEmptyInput() {
        for source in TextEncoding.allCases {
            for target in TextEncoding.allCases {
                for text in ["", "aEIOu1234\n .,!?{}[]_+@&*% \t \r\n ✨"] {
                    XCTAssertEqual(TextToolkit.convert(text, from: source, to: target), text)
                }
            }
        }
    }
}
