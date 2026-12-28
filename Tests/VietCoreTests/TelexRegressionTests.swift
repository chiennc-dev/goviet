import XCTest
@testable import VietCore

final class TelexRegressionTests: XCTestCase {
    // Replay edits exactly as an editor that already has text before the cursor.
    // Record every visible result so a later keystroke cannot hide dropped text.
    private func trace(_ keys: String, method: TypingMethod = .telex, free: Bool = true,
                       restore: Bool = false, file: StaticString = #filePath, line: UInt = #line) -> [String] {
        let prefix = "Đã gõ 👩‍💻 "
        var text = prefix
        var session = TypingSession()
        var settings = InputSettings()
        settings.options = TypingOptions(method: method, freeMarking: free)
        settings.autoRestore = restore
        return keys.map { ch in
            let key: TypingKey = ch == "⌫" ? .backspace : .character(ch)
            let edit = session.process(key, settings: settings)
            XCTAssertLessThanOrEqual(edit.delete, text.count - prefix.count, keys, file: file, line: line)
            text = String(text.dropLast(edit.delete)) + edit.insert
            if edit.forward {
                if ch == "⌫" {
                    if !text.isEmpty { text.removeLast() }
                } else {
                    text.append(ch)
                }
            }
            XCTAssertTrue(text.hasPrefix(prefix), keys, file: file, line: line)
            return String(text.dropFirst(prefix.count))
        }
    }

    private func check(_ examples: [String: String], method: TypingMethod = .telex, free: Bool = true,
                       file: StaticString = #filePath, line: UInt = #line) {
        let options = TypingOptions(method: method, freeMarking: free)
        for (keys, expected) in examples {
            let context = "\(method.rawValue) \(keys)"
            XCTAssertEqual(VietnameseConverter.convert(keys, options: options), expected, context, file: file, line: line)
            XCTAssertEqual(trace(keys, method: method, free: free).last, expected, context, file: file, line: line)
        }
    }

    func testReportedSequencesAtEachKeystroke() {
        XCTAssertEqual(trace("as"), ["a", "á"])
        XCTAssertEqual(trace("chuaw"), ["c", "ch", "chu", "chua", "chưa"])
        XCTAssertEqual(trace("chuwa"), ["c", "ch", "chu", "chư", "chưa"])
        XCTAssertEqual(trace("chwa"), ["c", "ch", "chư", "chưa"])
        // A precomposed character supplied by another input source is literal.
        XCTAssertEqual(trace("chuaư"), ["c", "ch", "chu", "chua", "chuaư"])
        XCTAssertEqual(trace("c h u a ư a s").last, "c h u a ư a s")
        XCTAssertEqual(trace("as chuaw as").last, "á chưa á")
    }

    func testChangedSuffixContainsTheAccentedCharacter() {
        let settings = InputSettings()
        for (stem, mark, replacement) in [
            ("a", Character("s"), TextEdit(delete: 1, insert: "á")),
            ("chua", "w", TextEdit(delete: 2, insert: "ưa")),
            ("chu", "w", TextEdit(delete: 1, insert: "ư")),
            ("ch", "w", TextEdit(insert: "ư"))
        ] {
            var session = TypingSession()
            for ch in stem { XCTAssertEqual(session.process(.character(ch), settings: settings), .pass) }
            XCTAssertEqual(session.process(.character(mark), settings: settings), replacement, stem + String(mark))
        }
    }

    func testShapeAndToneInEitherOrder() {
        for method in [TypingMethod.telex, .simpleTelex] {
            check(["aw": "ă", "uw": "ư", "ow": "ơ", "as": "á", "aS": "á", "As": "Á",
                   "AS": "Á", "aws": "ắ", "asw": "ắ", "ows": "ớ", "osw": "ớ",
                   "uws": "ứ", "usw": "ứ", "uwos": "ướ", "uows": "ướ", "uwows": "ướ",
                   "CHUAW": "CHƯA", "ChuaW": "Chưa", "ChUWAs": "ChỨA",
                   "chuaws": "chứa", "chuasw": "chứa", "chuwas": "chứa",
                   "chuwsa": "chứa", "chuawf": "chừa", "chuarw": "chửa",
                   "chuawx": "chữa", "chuawj": "chựa"], method: method)
        }
    }

    func testRepeatedModifiersAndReplacement() {
        check(["w": "ư", "ww": "w", "www": "ww", "W": "Ư", "WW": "W", "aww": "aw",
               "oww": "ow", "uww": "uw", "ass": "as", "asf": "à", "asfs": "á", "asz": "a",
               "awsz": "ă", "chuaww": "chuaw", "chuawsz": "chưa", "chuawsf": "chừa"])
    }

    func testHornPairBeforeCodaAndExplicitSecondMark() {
        for method in [TypingMethod.telex, .simpleTelex] {
            XCTAssertEqual(trace("nuwosc", method: method), ["n", "nu", "nư", "nươ", "nướ", "nước"])
            check(["uwo": "ươ", "uwow": "ươ", "uwso": "ướ", "uwosw": "ướ",
                   "UWOS": "ƯỚ", "Uwos": "Ướ", "uwOs": "ưỚ", "uwosz": "ươ",
                   "uwoss": "ươs", "uwosf": "ườ", "uwost": "ướt", "uwowst": "ướt",
                   "giuwongf": "giường", "giuwowngf": "giường", "giowis": "giới",
                   "quowr": "quở", "quoocs": "quốc", "huow": "huơ", "thuowr": "thuở",
                   "huowu": "hươu", "thuowng": "thương"], method: method)
        }
        check(["u7o": "ươ", "u7o1": "ướ", "u7o71": "ướ", "uo71": "ướ",
               "nu7o1c": "nước", "giu7ong2": "giường", "quo73": "quở", "quo6c1": "quốc",
               "huo7": "huơ", "thuo73": "thuở", "huo7u": "hươu"], method: .vni)
        check(["u+o": "ưo", "u+o+'": "ướ", "thuo+?": "thuở", "quo+?": "quở"], method: .viqr)
        XCTAssertEqual(trace("uwos⌫os").suffix(4), ["ướ", "ư", "ươ", "ướ"])
    }

    func testOnsetsCodasAndWholePhrase() {
        check(["muaw": "mưa", "suawx": "sữa", "truaw": "trưa", "thuaw": "thưa",
               "giuawx": "giữa", "giuWxa": "giữa", "giwax": "giữa",
               "nguwas": "ngứa", "quawng": "quăng", "thawngs": "thắng",
               "nguoifw": "người", "nuowcs": "nước", "dduowngf": "đường",
               "vuownf": "vườn", "truowcs": "trước", "thuws": "thứ",
               "muwowi": "mươi", "muowfi": "mười", "truongwf": "trường",
               "nuwowsc": "nước", "nuowsc": "nước", "nwowsc": "nước",
               "ruowuj": "rượu", "thuowng": "thương", "tieengs": "tiếng"])
        for restore in [false, true] {
            XCTAssertEqual(trace("Truaw nay chuaw awn, uoongs suawx chuaw?", restore: restore).last,
                           "Trưa nay chưa ăn, uống sữa chưa?")
        }
    }

    func testFreeMarkingAndOtherMethods() {
        check(["chuwa": "chưa", "chuaw": "chuaw", "thangw": "thangw", "thawng": "thăng",
               "aws": "ắ", "as": "á"], free: false)
        check(["w": "w", "chwa": "chwa", "chuwa": "chưa", "chuaw": "chưa"], method: .simpleTelex)
        check(["w": "w", "as": "as", "a1": "á", "a81": "ắ", "chuaw": "chuaw",
               "chu7a": "chưa", "chua7": "chưa", "chua71": "chứa"], method: .vni)
    }

    func testBackspaceThenContinueTyping() {
        XCTAssertEqual(trace("as⌫as"), ["a", "á", "", "a", "á"])
        XCTAssertEqual(trace("chuaw⌫as").suffix(4), ["chưa", "chư", "chưa", "chứa"])
        XCTAssertEqual(trace("chuaws⌫fa").suffix(4), ["chứa", "chứ", "chừ", "chừa"])
        XCTAssertEqual(trace("chuw⌫wa").suffix(4), ["chư", "ch", "chư", "chưa"])
    }
}
